import QtQuick
import BioLabStudio
import "../js/Bio.js" as Bio
import "../js/Records.js" as Records

WorkPage {
    id: root

    readonly property var database: Records.databases[databaseChoice.currentIndex]
    readonly property var mode: database.modes[modeChoice.currentIndex] || database.modes[0]
    readonly property bool filterable: mode.kind !== "accession" && mode.kind !== "id"

    // ------------------------------------------------------------
    // Results of the last search, with the database they came from
    // ------------------------------------------------------------
    property var rows: null
    property var source: Records.databases[0]
    property string total: ""
    property string term: ""
    property string advice: ""
    property int currentRow: -1
    readonly property var selected: rows && currentRow >= 0 ? rows[currentRow] : null
    // Kept while the inspector slides shut, so it does not empty on the way out.
    property var detailed: null
    onSelectedChanged: {
        if (selected) {
            detailed = selected
            transfer.problem = ""
            inspector.scrollToTop()
        }
    }

    // Longer records would take minutes to download and hold up the window
    // while they are parsed.
    readonly property int longestRecord: 5000000

    function search() {
        var text = field.text.trim()
        if (!text.length || request.busy)
            return
        var key = database.key, kind = mode.kind, from = database
        if (rows && !rows.length)
            rows = null
        var species = filterable ? organism.text.trim() : ""
        var curatedOnly = filterable && from.curated.length > 0 && curated.checked
        var query = Records.query(key, kind, text, species, curatedOnly)
        var label = "Searching " + from.name + "…"
        var hint = kind === "id" ? "Check the number." : kind === "accession" ? "Check the accession."
                 : species.length || curatedOnly ? "Check the spelling or remove a filter." : "Check the spelling or try fewer words."

        function show(found, count) {
            table.sortColumn = -1
            root.source = from
            root.term = text
            root.advice = hint
            root.currentRow = -1
            root.rows = found
            root.total = count || ""
            if (found.length === 1)
                root.currentRow = 0
        }
        // ESearch answers with IDs only; a second request describes them.
        function describe(operation, answerKind, convert) {
            return function (answer) {
                if (answer.ERROR) {
                    request.fail("NCBI could not run this search: " + answer.ERROR)
                    return
                }
                var ids = answer.idlist || []
                if (!ids.length) {
                    show([])
                    return
                }
                request.ask(label, answerKind, function () { databaseExplorer[operation](ids.join(","), key) },
                            function (result) { show(convert(result, key), answer.count) })
            }
        }

        switch (key) {
        case "nuccore":
            if (kind === "accession")
                request.ask(label, "nucleotideSummary", function () { databaseExplorer.summarizeNucleotide(text) },
                            function (result) { show(Records.fromSequenceSummary(result, key)) })
            else
                request.ask(label, "nucleotideSearch", function () { databaseExplorer.searchNucleotide(query) },
                            describe("summarizeNucleotide", "nucleotideSummary", Records.fromSequenceSummary))
            break
        case "protein":
            if (kind === "accession")
                request.ask(label, "proteinSummary", function () { databaseExplorer.summarizeProtein(text) },
                            function (result) { show(Records.fromSequenceSummary(result, key)) })
            else
                request.ask(label, "proteinSearch", function () { databaseExplorer.searchProtein(query) },
                            describe("summarizeProtein", "proteinSummary", Records.fromSequenceSummary))
            break
        case "gene":
            request.ask(label, "geneSearch", function () { databaseExplorer.searchGene(query) },
                        describe("summarizeNucleotide", "nucleotideSummary", Records.fromGeneSummary))
            break
        case "biosample":
            request.ask(label, "lookup", function () { ncbiClient.fetchAccession(text, "biosample") },
                        function (record) { show(Records.fromBioSampleText(record)) })
            break
        case "uniprot":
            if (kind === "accession")
                request.ask(label, "uniprotEntry", function () { uniProtClient.searchByAccession(text.toUpperCase()) },
                            function (entry) { show(Records.fromUniProt([JSON.parse(entry)])) })
            else
                request.ask(label, "uniprotSearch", function () { uniProtClient.searchByKeyword(query) },
                            function (result) { show(Records.fromUniProt(result.results)) })
            break
        case "ena":
            if (kind === "accession")
                request.ask(label, "enaAccession", function () { enaClient.searchByAccession(text) },
                            function (result) { show(Records.fromEna(result)) })
            else
                request.ask(label, "enaSearch", function () { enaClient.searchByText(query) },
                            function (result) { show(Records.fromEna(result)) })
            break
        case "ddbj":
            request.ask(label, "ddbjFlatFile", function () { ddbjClient.fetchFlatFile(text.toUpperCase()) },
                        function (data) { show(Records.fromDdbjFlatFile(data, text.toUpperCase())) })
            break
        }
    }

    // ------------------------------------------------------------
    // Record text
    // ------------------------------------------------------------
    function formats(row) {
        switch (source.key) {
        case "nuccore": return ["FASTA"]
        case "protein": return ["FASTA", "GenPept"]
        case "gene": return ["Gene record"]
        case "biosample": return ["BioSample record"]
        case "uniprot": return ["FASTA", "Entry JSON"]
        case "ena": return row.run ? ["Run XML"] : ["FASTA", "EMBL"]
        case "ddbj": return ["Flat file", "FASTA", "XML"]
        }
        return []
    }

    readonly property bool opensAsSequence: detailed !== null && source.key !== "gene" && source.key !== "biosample" && !detailed.run

    // Hands the text of one record, in one format, to `use`.
    function obtain(row, format, use) {
        if (!row.run && row.length > longestRecord) {
            transfer.problem = "This record is " + Bio.lengthText(row.length, row.unit)
                + ". Records longer than " + Bio.lengthText(longestRecord, "DNA") + " are not loaded here; open it at its source instead."
            return
        }
        if (transfer.busy)
            return
        var accession = row.accession
        function checked(text) {
            if (text.trim().length && !/^No results\./.test(text))
                use(text.trim() + "\n")
            else
                transfer.problem = "The service returned an empty record."
        }
        function fetch(kind, send) { transfer.ask("Loading " + format + "…", kind, send, checked) }

        switch (source.key + " " + format) {
        case "nuccore FASTA": fetch("nucleotideFetch", function () { databaseExplorer.fetchNucleotide(accession) }); break
        case "protein FASTA": fetch("lookup", function () { ncbiClient.fetchAccession(accession, "protein") }); break
        case "protein GenPept": fetch("proteinFetch", function () { databaseExplorer.fetchProteinRecord(accession) }); break
        case "gene Gene record": fetch("lookup", function () { ncbiClient.fetchAccession(accession + "[uid]", "gene") }); break
        case "uniprot FASTA": checked(row.fasta); break
        case "uniprot Entry JSON": checked(row.json); break
        case "ena FASTA": fetch("enaFasta", function () { enaClient.fetchFasta(accession) }); break
        case "ena EMBL": fetch("enaEmbl", function () { enaClient.fetchEmbl(accession) }); break
        case "ena Run XML": fetch("enaXml", function () { enaClient.fetchXml(accession) }); break
        case "ddbj FASTA": fetch("ddbjFasta", function () { ddbjClient.fetchFasta(row.requested) }); break
        case "ddbj XML": fetch("ddbjXml", function () { ddbjClient.fetchXml(row.requested) }); break
        default: checked(row.text || "")
        }
    }

    function view(row, format) {
        var origin = source.name
        obtain(row, format, function (text) {
            Workspace.recordTextRequested({
                title: row.symbol || row.accession, subtitle: format + " from " + origin + (row.title ? " · " + row.title : ""),
                text: text, importable: /^(FASTA|GenPept|EMBL|Flat file)$/.test(format), origin: origin
            })
        })
    }

    // The format that carries the most about a record goes to the workspace.
    function openSequence(row) {
        var origin = source.name
        obtain(row, { protein: "GenPept", ena: "EMBL", ddbj: "Flat file" }[source.key] || "FASTA",
               function (text) { Workspace.reportImport(Workspace.importText(text, "", origin)) })
    }

    // ------------------------------------------------------------
    // Requests: one for searches, one for record text
    // ------------------------------------------------------------
    Request { id: request }
    Request { id: transfer }

    function answer(kind, payload, error) {
        (transfer.expects(kind) ? transfer : request).answer(kind, payload, error)
    }

    Connections {
        target: databaseExplorer
        function onNucleotideSearchCompleted(result, error) { root.answer("nucleotideSearch", result, error) }
        function onProteinSearchCompleted(result, error) { root.answer("proteinSearch", result, error) }
        function onGeneSearchCompleted(result, error) { root.answer("geneSearch", result, error) }
        function onNucleotideSummaryCompleted(result, error) { root.answer("nucleotideSummary", result, error) }
        function onProteinSummaryCompleted(result, error) { root.answer("proteinSummary", result, error) }
        function onNucleotideFetchCompleted(text, error) { root.answer("nucleotideFetch", text, error) }
        function onProteinFetchCompleted(text, error) { root.answer("proteinFetch", text, error) }
    }
    Connections {
        target: uniProtClient
        function onSearchCompleted(result, error) { root.answer("uniprotSearch", result, error) }
        function onEntryRetrieved(accession, text, error) { root.answer("uniprotEntry", text, error) }
    }
    Connections {
        target: enaClient
        function onSearchCompleted(result, error) { root.answer("enaSearch", result, error) }
        function onAccessionSearchCompleted(result, error) { root.answer("enaAccession", result, error) }
        function onFastaRetrieved(text, error) { root.answer("enaFasta", text, error) }
        function onEmblRetrieved(text, error) { root.answer("enaEmbl", text, error) }
        function onXmlRetrieved(text, error) { root.answer("enaXml", text, error) }
        function onDownloadProgress(received, total) { if (transfer.expects("enaFasta")) transfer.received = received }
    }
    Connections {
        target: ddbjClient
        function onFlatFileCompleted(accession, text) { root.answer("ddbjFlatFile", text, "") }
        function onFastaCompleted(accession, text) { root.answer("ddbjFasta", text, "") }
        function onXmlCompleted(accession, text) { root.answer("ddbjXml", text, "") }
        function onDownloadProgress(received, total) { if (transfer.expects("ddbjFasta")) transfer.received = received }
        function onFetchError(error) {
            var message = error.replace(/^DDBJ[^:]*error: /, "")
            var kinds = ["ddbjFlatFile", "ddbjFasta", "ddbjXml"]
            kinds.forEach(function (kind) { root.answer(kind, "", message) })
        }
    }
    Connections {
        target: ncbiClient
        function onStateChanged() {
            // Starting a lookup reports too; only a result or an error counts.
            if (!ncbiClient.isLoading && (ncbiClient.hasResult || ncbiClient.errorMessage.length))
                root.answer("lookup", ncbiClient.resultFasta, ncbiClient.errorMessage
                    .replace(/^No record found.*/, "Record not found").replace(/^NCBI (network error|fetch failed): /, ""))
        }
    }

    // ------------------------------------------------------------
    // A term handed over by the toolbar search or another section
    // ------------------------------------------------------------
    function takeHandOff() {
        if (!Workspace.pendingDatabaseTerm.length)
            return
        field.text = Workspace.pendingDatabaseTerm
        Workspace.pendingDatabaseTerm = ""
        if (database.modes[0].kind !== "keyword")
            databaseChoice.currentIndex = 0
        modeChoice.currentIndex = 0
        search()
    }
    Connections {
        target: Workspace
        function onPendingDatabaseTermChanged() { root.takeHandOff() }
    }
    Component.onCompleted: takeHandOff()

    title: "Database explorer"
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
                    id: databaseChoice
                    width: 164
                    label: "Database"
                    model: Records.databases.map(function (d) { return d.name })
                    onCurrentIndexChanged: modeChoice.currentIndex = 0
                }
                GlassDropdown {
                    id: modeChoice
                    anchors.left: databaseChoice.right
                    anchors.leftMargin: 8
                    width: 116
                    label: "Search by"
                    enabled: count > 1
                    model: root.database.modes.map(function (m) { return m.text })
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
                visible: root.filterable || status.text.length > 0

                Row {
                    id: filters
                    height: parent.height
                    spacing: 14
                    visible: root.filterable

                    Row {
                        visible: root.database.organism
                        height: parent.height
                        spacing: 8
                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            text: "Organism"
                            font.pixelSize: Theme.fontSizeLabel
                            color: Theme.subtleTextColor
                        }
                        AppTextField {
                            id: organism
                            width: 184
                            height: parent.height
                            placeholderText: "Any, or Homo sapiens"
                            onAccepted: root.search()
                        }
                    }
                    AppCheckBox {
                        id: curated
                        visible: root.database.curated.length > 0
                        height: parent.height
                        text: root.database.curated
                    }
                }
                Text {
                    id: status
                    anchors.left: root.filterable ? filters.right : parent.left
                    anchors.leftMargin: root.filterable ? 14 : 2
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    horizontalAlignment: root.filterable ? Text.AlignRight : Text.AlignLeft
                    elide: Text.ElideRight
                    font.pixelSize: Theme.fontSizeLabel
                    color: Theme.subtleTextColor
                    text: {
                        if (!root.rows || !root.rows.length)
                            return ""
                        if (request.busy)
                            return request.label
                        var n = root.rows.length, all = Number(root.total)
                        return (all > n ? "First " + n + " of " + Bio.groupDigits(all)
                              : (root.source.key === "uniprot" && n === 25) || (root.source.key === "ena" && n === 20) ? "First " + n + " matches"
                              : Bio.plural(n, "match", "matches")) + " in " + root.source.name
                    }
                }
            }
            InlineMessage { width: parent.width; text: request.problem }
        }
        Rectangle {
            id: rule
            y: form.y + form.height + 10
            width: parent.width
            height: 1
            color: Theme.borderColor
        }

        DataTable {
            id: table
            anchors.fill: parent
            anchors.topMargin: rule.y + 1
            visible: root.rows !== null && root.rows.length > 0
            opacity: request.busy ? 0.5 : 1
            Behavior on opacity { NumberAnimation { duration: Theme.animationFast } }
            rows: root.rows || []
            currentRow: root.currentRow
            onPicked: function (row) { root.currentRow = row }
            onActivated: function (row) {
                root.currentRow = row
                if (root.opensAsSequence)
                    root.openSequence(rows[row])
            }

            readonly property var plain: [
                { title: "Accession", key: "accession", width: 128, mono: true },
                { title: "Title", key: "title", fill: 2 },
                { title: "Organism", key: "organism", fill: 1, hideBelow: 540 },
                { title: "Length", key: "length", width: 104, align: "right", format: function (r) { return Bio.lengthText(r.length, r.unit) } },
                { title: "Updated", key: "updated", width: 84, quiet: true, hideBelow: 720 }
            ]
            columns: ({
                gene: [
                    { title: "Symbol", key: "symbol", width: 110 },
                    { title: "Name", key: "title", fill: 2 },
                    { title: "Organism", key: "organism", fill: 1.1 },
                    { title: "Location", key: "location", width: 120, hideBelow: 640 },
                    { title: "Gene ID", key: "accession", width: 88, mono: true, hideBelow: 540 }
                ],
                uniprot: [
                    { title: "Accession", key: "accession", width: 96, mono: true },
                    { title: "Protein", key: "title", fill: 1.8 },
                    { title: "Gene", key: "gene", width: 82, hideBelow: 540 },
                    { title: "Organism", key: "organism", fill: 1.1 },
                    { title: "Length", key: "length", width: 76, align: "right", format: function (r) { return Bio.lengthText(r.length, r.unit) } },
                    { title: "Status", key: "status", width: 84, quiet: true, hideBelow: 720 }
                ],
                biosample: [
                    { title: "Accession", key: "accession", width: 128, mono: true },
                    { title: "Title", key: "title", fill: 2 },
                    { title: "Organism", key: "organism", fill: 1 }
                ]
            })[root.source.key] || plain
        }
        EmptyState {
            anchors.fill: parent
            anchors.topMargin: rule.y
            visible: !table.visible
            busy: request.busy
            iconName: root.rows ? "search" : "database"
            title: request.busy ? request.label : root.rows ? "No records found" : "Search a public database"
            text: request.busy ? "" : root.rows
                ? "Nothing in " + root.source.name + " matches “" + root.term + "”. " + root.advice
                : "Results open here with their accession details. Any sequence record can be imported into Sequence Explorer."
        }
    }

    FloatingInspector {
        id: inspector
        readonly property var record: root.detailed || ({ details: [] })

        anchors.right: parent.right
        height: parent.height
        open: root.selected !== null
        title: record.title || record.accession || ""
        subtitle: record.symbol || ""
        onClosed: root.currentRow = -1

        MetadataPanel {
            width: parent.width
            entries: [
                { label: root.source.key === "gene" ? "Gene ID" : "Accession", value: inspector.record.accession, mono: true },
                { label: "Organism", value: inspector.record.organism },
                { label: inspector.record.run ? "Bases" : "Length", value: Bio.lengthText(inspector.record.length, inspector.record.unit), optional: true },
                { label: "Database", value: root.source.name }
            ].concat(inspector.record.details)
        }
        Column {
            width: parent.width
            spacing: 6
            Text {
                text: "View record"
                font.pixelSize: Theme.fontSizeLabel
                color: Theme.subtleTextColor
            }
            Flow {
                width: parent.width
                spacing: Theme.spacingSmall
                Repeater {
                    model: root.detailed ? root.formats(root.detailed) : []
                    SecondaryActionButton {
                        required property string modelData
                        text: modelData
                        enabled: !transfer.busy
                        onClicked: root.view(root.detailed, modelData)
                    }
                }
            }
            Row {
                visible: transfer.busy
                spacing: 8
                BusySpinner { width: 14; height: 14 }
                Text {
                    text: transfer.label + (transfer.received > 0 ? "  " + Bio.sizeText(transfer.received) : "")
                    font.pixelSize: Theme.fontSizeLabel
                    color: Theme.subtleTextColor
                }
            }
            InlineMessage { width: parent.width; text: transfer.problem }
        }
        Column {
            width: parent.width
            spacing: 5
            visible: !!inspector.record.note
            Text {
                text: inspector.record.noteTitle || ""
                font.pixelSize: Theme.fontSizeLabel
                color: Theme.subtleTextColor
            }
            TextEdit {
                width: parent.width
                text: inspector.record.note || ""
                readOnly: true
                selectByMouse: true
                wrapMode: TextEdit.Wrap
                textFormat: TextEdit.PlainText
                font.pixelSize: Theme.fontSizeNormal
                color: Theme.textColor
                selectionColor: Theme.pastelGreen
                selectedTextColor: Theme.textColor
            }
        }

        footer: [
            PrimaryActionButton {
                visible: root.opensAsSequence
                text: "Open in Sequence Explorer"
                enabled: !transfer.busy
                onClicked: root.openSequence(root.detailed)
            },
            SecondaryActionButton {
                text: "Open at source"
                iconName: "external"
                onClicked: Qt.openUrlExternally(root.detailed.url)
            }
        ]
    }
}
