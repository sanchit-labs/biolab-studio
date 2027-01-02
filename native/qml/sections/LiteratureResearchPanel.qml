import QtQuick
import QtQuick.Controls.Basic
import BioLabStudio
import "../js/Bio.js" as Bio
import "../js/Papers.js" as Papers

WorkPage {
    id: root

    readonly property var sources: [
        { name: "Europe PMC", modes: [
            { kind: "keyword", text: "Keyword", hint: "Topic, title words or author" }
        ] },
        { name: "PubMed", modes: [
            { kind: "keyword", text: "Keyword", hint: "Topic, title words or author" },
            { kind: "author", text: "Author", hint: "For example Sanger F" },
            { kind: "journal", text: "Journal", hint: "For example Nature" },
            { kind: "pmid", text: "PMID", hint: "One or more PMIDs, separated by commas" }
        ] }
    ]
    readonly property var modes: sources[sourceChoice.currentIndex].modes
    readonly property var mode: modes[modeChoice.currentIndex] || modes[0]
    readonly property bool dated: mode.kind !== "pmid"

    property var papers: null
    property string total: ""
    property string term: ""
    property string origin: ""
    property string advice: ""
    property int currentRow: -1
    readonly property var selected: papers && currentRow >= 0 ? papers[currentRow] : null
    // Kept while the inspector slides shut, so it does not empty on the way out.
    property var detailed: null
    onCurrentRowChanged: inspector.scrollToTop()
    onSelectedChanged: if (selected) detailed = selected

    function show(found, count) {
        currentRow = -1
        papers = found
        total = String(count || "")
        list.positionViewAtBeginning()
        if (found.length === 1)
            currentRow = 0
    }

    function search() {
        var text = field.text.trim()
        if (!text.length || request.busy)
            return
        if (papers && !papers.length)
            papers = null
        var kind = mode.kind, name = sources[sourceChoice.currentIndex].name
        var from = yearFrom.value, to = yearTo.value
        if (kind === "keyword" && from > 0 && to > 0 && from > to) {
            request.problem = "The first year is later than the last year."
            return
        }
        var label = "Searching " + name + "…"

        function accept(found, count) {
            root.term = text
            root.origin = name
            root.advice = kind === "pmid" ? "Check the number." : from > 0 || to > 0 ? "Try fewer words or a wider range of years."
                                                                                   : "Check the spelling or try fewer words."
            root.show(found, count)
        }
        if (name === "Europe PMC") {
            request.ask(label, "europePmc", function () { literatureSearch.searchEuropePMC(text, from, to) },
                        function (result) { accept(Papers.fromEuropePmc(result), result.hitCount) })
            return
        }
        // PubMed answers in steps: IDs, then summaries, then abstracts.
        function summarise(ids, count) {
            request.ask(label, "summary", function () { literatureSearch.searchByPMID(ids) }, function (result) {
                accept(Papers.fromPubMedSummary(result), count)
                root.loadAbstracts()
            })
        }
        if (kind === "pmid") {
            var ids = text.match(/\d+/g)
            if (ids)
                summarise(ids.join(","), 0)
            else
                request.problem = "A PMID is a number, for example 13054692."
            return
        }
        request.ask(label, "search", function () {
            if (kind === "author")
                literatureSearch.searchByAuthor(text, from)
            else if (kind === "journal")
                literatureSearch.searchByJournal(text, from)
            else
                literatureSearch.searchPubMed(from > 0 || to > 0
                    ? "(" + text + ") AND " + (from || 1000) + ":" + (to || 3000) + "[Date - Publication]" : text)
        }, function (result) {
            if (result.ERROR)
                request.fail("PubMed could not run this search: " + result.ERROR)
            else if (!(result.idlist || []).length)
                accept([], 0)
            else
                summarise(result.idlist.join(","), result.count)
        })
    }

    function loadAbstracts() {
        var ids = papers.map(function (p) { return p.pmid }).filter(function (id) { return id.length > 0 })
        if (!ids.length)
            return
        abstracts.ask("Loading abstracts…", "abstracts", function () { literatureSearch.fetchPubMedAbstracts(ids.join(",")) }, function (answer) {
            var found = Papers.splitPubMedAbstracts(answer.text || "")
            var at = list.contentY
            root.papers = root.papers.map(function (p) {
                return found[p.pmid] ? Object.assign({}, p, { abstractText: found[p.pmid] }) : p
            })
            list.contentY = at
        })
    }

    Request { id: request }
    Request { id: abstracts }

    Connections {
        target: literatureSearch
        function onEuropePMCSearchCompleted(result, error) { request.answer("europePmc", result, error) }
        function onPubMedSearchCompleted(result, error) { request.answer("search", result, error) }
        function onPubMedSummaryCompleted(result, error) { request.answer("summary", result, error) }
        function onPubMedAbstractsCompleted(result, error) { abstracts.answer("abstracts", result, error) }
    }

    function takeHandOff() {
        if (!Workspace.pendingLiteratureTerm.length)
            return
        field.text = Workspace.pendingLiteratureTerm
        Workspace.pendingLiteratureTerm = ""
        modeChoice.currentIndex = 0
        yearFrom.value = 0
        yearTo.value = 0
        search()
    }
    Connections {
        target: Workspace
        function onPendingLiteratureTermChanged() { root.takeHandOff() }
    }
    Component.onCompleted: takeHandOff()

    title: "Literature research"
    description: appController.sectionDescription

    ContentCard {
        anchors.left: parent.left
        anchors.right: inspector.left
        height: parent.height
        padding: 0

        Column {
            id: form
            x: 10
            y: 10
            width: parent.width - 20
            spacing: 8

            Item {
                width: parent.width
                height: Theme.controlHeight

                GlassDropdown {
                    id: sourceChoice
                    width: 124
                    label: "Source"
                    model: root.sources.map(function (s) { return s.name })
                    onCurrentIndexChanged: modeChoice.currentIndex = 0
                }
                GlassDropdown {
                    id: modeChoice
                    anchors.left: sourceChoice.right
                    anchors.leftMargin: 8
                    width: 104
                    label: "Search by"
                    enabled: count > 1
                    model: root.modes.map(function (m) { return m.text })
                }
                SearchField {
                    id: field
                    anchors.left: modeChoice.right
                    anchors.leftMargin: 8
                    anchors.right: go.left
                    anchors.rightMargin: 8
                    placeholderText: root.mode.hint
                    onAccepted: root.search()
                }
                PrimaryActionButton {
                    id: go
                    anchors.right: parent.right
                    text: "Search"
                    busy: request.busy
                    enabled: field.text.trim().length > 0 && !request.busy
                    onClicked: root.search()
                }
            }
            Item {
                width: parent.width
                height: 28
                visible: root.dated || status.text.length > 0

                Row {
                    id: years
                    height: parent.height
                    spacing: 8
                    visible: root.dated

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: root.mode.kind === "keyword" ? "Published" : "Year"
                        font.pixelSize: Theme.fontSizeLabel
                        color: Theme.subtleTextColor
                    }
                    NumberField {
                        id: yearFrom
                        height: parent.height
                        to: 2100
                        blankAtZero: true
                        hint: root.mode.kind === "keyword" ? "From" : "Any"
                        label: root.mode.kind === "keyword" ? "From year" : "Year"
                        onAccepted: root.search()
                    }
                    NumberField {
                        id: yearTo
                        height: parent.height
                        visible: root.mode.kind === "keyword"
                        to: 2100
                        blankAtZero: true
                        hint: "To"
                        label: "To year"
                        onAccepted: root.search()
                    }
                }
                Text {
                    id: status
                    anchors.left: root.dated ? years.right : parent.left
                    anchors.leftMargin: root.dated ? 14 : 2
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    horizontalAlignment: root.dated ? Text.AlignRight : Text.AlignLeft
                    elide: Text.ElideRight
                    font.pixelSize: Theme.fontSizeLabel
                    color: Theme.subtleTextColor
                    text: {
                        if (!root.papers || !root.papers.length)
                            return ""
                        if (request.busy)
                            return request.label
                        if (abstracts.busy)
                            return abstracts.label
                        var n = root.papers.length, all = Number(root.total)
                        return (all > n ? "First " + n + " of " + Bio.groupDigits(all) : Bio.plural(n, "article")) + " in " + root.origin
                    }
                }
            }
            InlineMessage {
                width: parent.width
                text: request.problem || (abstracts.problem.length ? "Abstracts could not be loaded. " + abstracts.problem : "")
            }
        }
        Rectangle {
            id: rule
            y: form.y + form.height + 10
            width: parent.width
            height: 1
            color: Theme.borderColor
        }

        ListView {
            id: list
            anchors.fill: parent
            anchors.topMargin: rule.y + 1
            anchors.bottomMargin: 1
            topMargin: 4
            bottomMargin: 4
            clip: true
            visible: root.papers !== null && root.papers.length > 0
            opacity: request.busy ? 0.5 : 1
            Behavior on opacity { NumberAnimation { duration: Theme.animationFast } }
            boundsBehavior: Flickable.StopAtBounds
            activeFocusOnTab: true
            ScrollBar.vertical: AppScrollBar {}
            model: root.papers ? root.papers.length : 0

            function step(by) {
                if (!count)
                    return
                root.currentRow = Math.max(0, Math.min(count - 1, root.currentRow + by))
                positionViewAtIndex(root.currentRow, ListView.Contain)
            }
            Keys.onDownPressed: step(1)
            Keys.onUpPressed: step(-1)

            delegate: PaperRow {
                required property int index
                width: list.width
                paper: root.papers && root.papers[index] || ({})
                selected: index === root.currentRow
                last: index === list.count - 1
                onClicked: {
                    list.forceActiveFocus()
                    root.currentRow = index
                }
            }
        }
        EmptyState {
            anchors.fill: parent
            anchors.topMargin: rule.y
            visible: !list.visible
            busy: request.busy
            iconName: root.papers ? "search" : "literature"
            title: request.busy ? request.label : root.papers ? "No articles found" : "Search published research"
            text: request.busy ? "" : root.papers
                ? "Nothing in " + root.origin + " matches “" + root.term + "”. " + root.advice
                : "Read abstracts here, save citations to your project, and open full text where PubMed Central provides it."
        }
    }

    FloatingInspector {
        id: inspector
        readonly property var paper: root.detailed || ({})

        anchors.right: parent.right
        height: parent.height
        open: root.selected !== null
        title: paper.title || ""
        onClosed: root.currentRow = -1

        MetadataPanel {
            width: parent.width
            labelWidth: 78
            entries: [
                { label: "Authors", value: Papers.firstAuthors(inspector.paper.authors, 12) },
                { label: "Journal", value: inspector.paper.journal },
                { label: "Published", value: inspector.paper.date },
                { label: "Reference", value: inspector.paper.reference, optional: true },
                { label: "Type", value: inspector.paper.kind, optional: true },
                { label: "PMID", value: inspector.paper.pmid, mono: true, optional: true, link: "https://pubmed.ncbi.nlm.nih.gov/" + inspector.paper.pmid + "/" },
                { label: "DOI", value: inspector.paper.doi, mono: true, optional: true, link: "https://doi.org/" + inspector.paper.doi },
                { label: "PMC", value: inspector.paper.pmcid, mono: true, optional: true, link: "https://pmc.ncbi.nlm.nih.gov/articles/" + inspector.paper.pmcid + "/" }
            ]
        }
        Column {
            width: parent.width
            spacing: 5
            Text {
                text: "Abstract"
                font.pixelSize: Theme.fontSizeLabel
                color: Theme.subtleTextColor
            }
            TextEdit {
                width: parent.width
                text: inspector.paper.abstractText || (abstracts.busy ? "Loading…" : "No abstract is available for this article.")
                readOnly: true
                selectByMouse: true
                wrapMode: TextEdit.Wrap
                textFormat: TextEdit.PlainText
                font.pixelSize: Theme.fontSizeNormal
                color: inspector.paper.abstractText ? Theme.textColor : Theme.subtleTextColor
                selectionColor: Theme.pastelGreen
                selectedTextColor: Theme.textColor
            }
        }
        Text {
            width: parent.width
            visible: !appController.isProjectOpen
            text: "Open a project to save citations."
            font.pixelSize: Theme.fontSizeLabel
            color: Theme.subtleTextColor
            wrapMode: Text.WordWrap
        }

        footer: [
            PrimaryActionButton {
                visible: !!inspector.paper.pmcid
                text: "Read full text"
                onClicked: Workspace.readArticle(root.detailed)
            },
            SecondaryActionButton {
                text: "Save citation"
                iconName: "bookmark"
                enabled: appController.isProjectOpen
                onClicked: Workspace.saveCitation(root.detailed)
            },
            SecondaryActionButton {
                visible: !inspector.paper.pmcid && (!!inspector.paper.doi || !!inspector.paper.pmid)
                text: inspector.paper.doi ? "Open at publisher" : "Open in PubMed"
                iconName: "external"
                onClicked: Qt.openUrlExternally(inspector.paper.doi ? "https://doi.org/" + inspector.paper.doi
                                                                    : "https://pubmed.ncbi.nlm.nih.gov/" + inspector.paper.pmid + "/")
            }
        ]
    }
}
