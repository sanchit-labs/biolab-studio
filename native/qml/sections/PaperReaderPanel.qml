import QtQuick
import QtQuick.Controls.Basic
import BioLabStudio
import "../js/Papers.js" as Papers

WorkPage {
    id: root

    property var article: null      // parseJats() result
    property var paper: null        // what was asked for
    property int fontSize: 15
    property int currentSection: 0
    readonly property string source: article ? "https://pmc.ncbi.nlm.nih.gov/articles/" + (article.pmcid || paper.pmcid) + "/" : ""

    function read(next) {
        paper = next
        tabs.currentIndex = 0
        pmcid.text = next.pmcid
        request.ask("Loading " + next.pmcid + "…", "article", function () { literatureSearch.fetchPubMedFullText(next.pmcid) }, function (xml) {
            var parsed = Papers.parseJats(xml)
            if (!parsed || (!parsed.title && !parsed.blocks.length)) {
                request.problem = "PubMed Central has no article " + next.pmcid + "."
                return
            }
            root.article = parsed
            root.currentSection = 0
            // Once the header has its new height.
            Qt.callLater(reader.positionViewAtBeginning)
            reader.forceActiveFocus()
            appController.recordActivity("paper", parsed.title, [parsed.journal, parsed.year || ""].filter(Boolean).join(" · "), "Paper Reader")
        })
    }
    function readTyped() {
        var digits = /^\s*(?:PMC)?\s*(\d+)\s*$/i.exec(pmcid.text)
        if (digits)
            read({ pmcid: "PMC" + digits[1] })
        else
            request.problem = "Enter a PubMed Central ID such as PMC7095418."
    }

    Request { id: request }
    Connections {
        target: literatureSearch
        function onPubMedFullTextCompleted(xml, error) { request.answer("article", xml, error) }
    }

    function takeHandOff() {
        if (Workspace.pendingDocuments) {
            Workspace.pendingDocuments = false
            tabs.currentIndex = 1
        }
        var next = Workspace.pendingArticle
        if (!next)
            return
        Workspace.pendingArticle = null
        read(next)
    }
    Connections {
        target: Workspace
        function onPendingArticleChanged() { root.takeHandOff() }
        function onPendingDocumentsChanged() { root.takeHandOff() }
    }
    Component.onCompleted: takeHandOff()

    title: "Paper reader"
    description: appController.sectionDescription
    context: tabs.currentIndex === 0 && article ? article.title : ""
    actions: SegmentedTabs { id: tabs; tabs: ["Article", "Documents", "Notes", "Citations"] }

    ProjectLibraryView {
        id: library
        anchors.fill: parent
        visible: tabs.currentIndex > 0
        section: tabs.tabs[Math.max(1, tabs.currentIndex)]
    }

    ContentCard {
        anchors.fill: parent
        padding: 0
        visible: tabs.currentIndex === 0

        Item {
            id: bar
            width: parent.width
            height: 50

            AppTextField {
                id: pmcid
                x: 10
                anchors.verticalCenter: parent.verticalCenter
                width: 150
                mono: text.length > 0
                placeholderText: "PubMed Central ID"
                onAccepted: root.readTyped()
            }
            SecondaryActionButton {
                id: openArticle
                anchors.left: pmcid.right
                anchors.leftMargin: 8
                anchors.verticalCenter: parent.verticalCenter
                text: "Read"
                busy: request.busy
                enabled: pmcid.text.trim().length > 0 && !request.busy
                onClicked: root.readTyped()
            }
            Row {
                anchors.right: parent.right
                anchors.rightMargin: 10
                anchors.verticalCenter: parent.verticalCenter
                spacing: Theme.spacingSmall
                visible: root.article !== null

                SecondaryActionButton {
                    text: "A−"
                    Accessible.name: "Smaller text"
                    enabled: root.fontSize > 13
                    onClicked: root.fontSize -= 1
                }
                SecondaryActionButton {
                    text: "A+"
                    Accessible.name: "Larger text"
                    enabled: root.fontSize < 20
                    onClicked: root.fontSize += 1
                }
                SecondaryActionButton {
                    text: "Save citation"
                    iconName: "bookmark"
                    enabled: appController.isProjectOpen
                    onClicked: Workspace.saveCitation({ title: root.article.title, authors: root.article.authors.join(", "), journal: root.article.journal,
                                                        year: root.article.year, doi: root.article.doi, pmid: root.article.pmid })
                }
                SecondaryActionButton { text: "Open in PMC"; iconName: "external"; onClicked: Qt.openUrlExternally(root.source) }
            }
        }
        InlineMessage {
            id: problem
            x: 10
            y: bar.height
            width: parent.width - 20
            text: request.problem
        }
        Rectangle {
            id: rule
            y: bar.height + (problem.visible ? problem.height + 10 : 0)
            width: parent.width
            height: 1
            color: Theme.borderColor
        }

        // Sections
        ListView {
            id: contents
            readonly property bool fits: parent.width >= 860
            anchors.top: rule.bottom
            anchors.bottom: parent.bottom
            anchors.bottomMargin: 1
            x: 1
            width: fits ? 220 : 0
            topMargin: 10
            bottomMargin: 10
            clip: true
            visible: fits && root.article !== null
            opacity: reader.opacity
            boundsBehavior: Flickable.StopAtBounds
            model: root.article ? root.article.sections : []
            currentIndex: root.currentSection
            highlightFollowsCurrentItem: false
            onCurrentIndexChanged: positionViewAtIndex(currentIndex, ListView.Contain)
            ScrollBar.vertical: AppScrollBar {}

            delegate: AbstractButton {
                id: entry
                required property var modelData
                required property int index
                readonly property bool current: index === root.currentSection
                width: contents.width
                height: name.height + 12
                hoverEnabled: true
                focusPolicy: Qt.NoFocus
                text: modelData.text
                onClicked: reader.go(index)
                contentItem: Item {
                    Text {
                        id: name
                        x: entry.modelData.level === 1 ? 18 : 30
                        width: parent.width - x - 14
                        anchors.verticalCenter: parent.verticalCenter
                        text: entry.text
                        textFormat: Text.PlainText
                        font.pixelSize: entry.modelData.level === 1 ? Theme.fontSizeNormal : Theme.fontSizeLabel
                        color: entry.current ? Theme.forestColor : entry.modelData.level === 1 ? Theme.textColor : Theme.subtleTextColor
                        wrapMode: Text.Wrap
                        maximumLineCount: 2
                        elide: Text.ElideRight
                    }
                }
                background: Rectangle {
                    anchors.fill: parent
                    anchors.leftMargin: 8
                    anchors.rightMargin: 8
                    radius: 6
                    color: entry.current ? Theme.mintSurface : entry.hovered ? Theme.rowHover : "transparent"
                }
            }
        }
        Rectangle {
            anchors.top: rule.bottom
            anchors.bottom: parent.bottom
            x: contents.width
            width: 1
            color: Theme.borderColor
            visible: contents.visible
        }

        // Text
        ListView {
            id: reader
            anchors.top: rule.bottom
            anchors.bottom: parent.bottom
            anchors.bottomMargin: 1
            anchors.left: parent.left
            anchors.leftMargin: contents.visible ? contents.width + 1 : 1
            anchors.right: parent.right
            anchors.rightMargin: 1
            clip: true
            visible: root.article !== null
            opacity: request.busy ? 0.45 : 1
            Behavior on opacity { NumberAnimation { duration: Theme.animationMedium } }
            boundsBehavior: Flickable.StopAtBounds
            bottomMargin: 40
            cacheBuffer: 1200
            activeFocusOnTab: true
            ScrollBar.vertical: AppScrollBar {}
            model: root.article ? root.article.blocks.length : 0

            readonly property real columnWidth: Math.min(width - 56, 660 + (root.fontSize - 15) * 30)
            readonly property real columnX: Math.round((width - columnWidth) / 2)

            function go(section) {
                positionViewAtIndex(root.article.sections[section].index, ListView.Beginning)
                forceActiveFocus()
                root.currentSection = section
            }
            function page(by) {
                contentY = Math.max(originY, Math.min(originY + contentHeight + bottomMargin - height, contentY + by * (height - 60)))
            }
            onContentYChanged: {
                if (!root.article)
                    return
                var top = indexAt(width / 2, contentY + 60), found = 0
                root.article.sections.forEach(function (s, i) { if (s.index <= top) found = i })
                root.currentSection = found
            }
            Keys.onSpacePressed: page(1)
            Keys.onPressed: function (event) {
                if (event.key === Qt.Key_PageDown || event.key === Qt.Key_PageUp) {
                    page(event.key === Qt.Key_PageDown ? 1 : -1)
                    event.accepted = true
                }
            }

            header: Item {
                width: reader.width
                height: intro.height + 28 + 8

                Column {
                    id: intro
                    x: reader.columnX
                    y: 28
                    width: reader.columnWidth
                    spacing: 10

                    TextEdit {
                        width: parent.width
                        text: root.article ? root.article.title : ""
                        readOnly: true
                        selectByMouse: true
                        wrapMode: TextEdit.Wrap
                        textFormat: TextEdit.PlainText
                        font.pixelSize: 24
                        font.weight: 600
                        color: Theme.textColor
                        selectionColor: Theme.pastelGreen
                        selectedTextColor: Theme.textColor
                    }
                    Text {
                        width: parent.width
                        visible: text.length > 0
                        text: root.article ? Papers.firstAuthors(root.article.authors.join(", "), 14) : ""
                        textFormat: Text.PlainText
                        font.pixelSize: 14
                        color: Theme.textColor
                        wrapMode: Text.Wrap
                    }
                    Text {
                        width: parent.width
                        text: root.article ? [root.article.journal, root.article.date, root.article.pmcid, root.article.doi ? "doi:" + root.article.doi : ""]
                            .filter(function (t) { return !!t }).join("  ·  ") : ""
                        textFormat: Text.PlainText
                        font.pixelSize: Theme.fontSizeLabel
                        color: Theme.subtleTextColor
                        wrapMode: Text.Wrap
                    }
                    InlineMessage {
                        width: parent.width
                        tone: "note"
                        text: !root.article ? "" : !root.article.bodyAvailable
                            ? "The publisher lets PubMed Central share only the abstract of this article. Open it in PMC to read the rest."
                            : root.article.figureCount ? "Figures appear here as captions. Open the article in PMC to see the images." : ""
                    }
                }
            }
            // ListView places its delegates at x 0, so the column is inset here.
            delegate: Item {
                required property int index
                width: reader.width
                height: words.implicitHeight

                ArticleBlock {
                    id: words
                    x: reader.columnX
                    width: reader.columnWidth
                    fontSize: root.fontSize
                    block: root.article && root.article.blocks[parent.index] || ({ kind: "p", html: "" })
                }
            }
        }

        EmptyState {
            anchors.fill: parent
            anchors.topMargin: rule.y
            visible: root.article === null
            busy: request.busy
            iconName: "paper"
            title: request.busy ? request.label : "Read an article"
            text: request.busy ? "" : "Enter a PubMed Central ID above, or choose Read full text on a result in Literature research."
            SecondaryActionButton { visible: !request.busy; text: "Search literature"; onClicked: appController.navigate("Literature Research") }
        }
    }
}
