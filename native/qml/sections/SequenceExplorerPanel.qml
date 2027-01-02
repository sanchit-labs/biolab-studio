import QtQuick
import BioLabStudio
import "../js/Bio.js" as Bio

WorkPage {
    id: root

    readonly property var typeNames: ["All types", "DNA", "RNA", "Protein"]
    readonly property var shown: {
        var needle = filter.text.trim().toLowerCase()
        var type = typeChoice.currentIndex > 0 ? typeNames[typeChoice.currentIndex] : ""
        return Workspace.sequences.filter(function (s) {
            return (!type || s.type === type)
                && (!needle || [s.name, s.accession, s.title, s.organism, s.source, s.origin].join(" ").toLowerCase().indexOf(needle) >= 0)
        })
    }
    readonly property var selected: Workspace.sequenceByUid(Workspace.selectedSequence)
    // Kept while the inspector slides shut, so it does not empty on the way out.
    property var detailed: null
    property string composition: ""

    onSelectedChanged: {
        if (!selected || (detailed && detailed.uid === selected.uid))
            return
        detailed = selected
        composition = describe(selected)
        inspector.scrollToTop()
    }

    function describe(record) {
        var protein = record.type === "Protein"
        var answer = Workspace.run(protein ? "summarizeProtein" : "summarizeNucleotide", record.sequence)
        if (answer.error.length)
            return ""
        return protein ? (answer.result.countStopCodons > 0 ? Bio.plural(answer.result.countStopCodons, "stop symbol") : "No stop symbols")
                       : (100 * answer.result.gcContent).toFixed(1) + "% GC"
    }

    title: "Sequence explorer"
    description: appController.sectionDescription
    actions: [
        SecondaryActionButton { text: "Paste"; iconName: "clipboard"; onClicked: Workspace.pasteSequenceRequested() },
        PrimaryActionButton { text: "Import file"; iconName: "import"; onClicked: Workspace.importSequenceRequested() }
    ]

    ContentCard {
        anchors.left: parent.left
        anchors.right: inspector.left
        height: parent.height
        padding: 0

        Item {
            id: bar
            width: parent.width
            height: 50
            visible: Workspace.sequences.length > 0

            SearchField {
                id: filter
                x: 10
                anchors.verticalCenter: parent.verticalCenter
                width: Math.min(280, parent.width - typeChoice.width - clear.width - 40)
                placeholderText: "Filter sequences"
            }
            GlassDropdown {
                id: typeChoice
                anchors.left: filter.right
                anchors.leftMargin: 8
                anchors.verticalCenter: parent.verticalCenter
                width: 116
                label: "Molecule type"
                model: root.typeNames
            }
            Text {
                anchors.right: clear.left
                anchors.rightMargin: 10
                anchors.verticalCenter: parent.verticalCenter
                visible: x > typeChoice.x + typeChoice.width + 8
                text: root.shown.length === Workspace.sequences.length ? Bio.plural(root.shown.length, "sequence")
                    : Bio.groupDigits(root.shown.length) + " of " + Bio.groupDigits(Workspace.sequences.length)
                font.pixelSize: Theme.fontSizeLabel
                color: Theme.subtleTextColor
            }
            ActionButton {
                id: clear
                anchors.right: parent.right
                anchors.rightMargin: 10
                anchors.verticalCenter: parent.verticalCenter
                text: "Remove all"
                ink: Theme.subtleTextColor
                onClicked: Workspace.confirmRequested("Remove all sequences?",
                    "They are removed from this session only. Files and databases they came from are not changed.",
                    "Remove all", Workspace.clearSequences)
            }
        }
        Rectangle { y: bar.height; width: parent.width; height: 1; color: Theme.borderColor; visible: bar.visible }

        DataTable {
            anchors.fill: parent
            anchors.topMargin: bar.height + 1
            visible: root.shown.length > 0
            rows: root.shown
            currentRow: rows.findIndex(function (r) { return r.uid === Workspace.selectedSequence })
            onPicked: function (row) { Workspace.selectedSequence = rows[row].uid }
            onActivated: function (row) { Workspace.analyse(rows[row].uid) }
            columns: [
                { title: "Accession", key: "accession", width: 124, mono: true },
                { title: "Name", key: "title", fill: 1.7, format: function (r) { return r.title || r.name } },
                { title: "Organism", key: "organism", fill: 1, hideBelow: 560 },
                { title: "Type", key: "type", width: 58 },
                { title: "Length", key: "length", width: 92, align: "right", format: function (r) { return Bio.lengthText(r.length, r.type) } },
                { title: "Source", key: "source", fill: 0.9, quiet: true, hideBelow: 760, format: function (r) { return r.source || r.origin } }
            ]
        }
        EmptyState {
            anchors.fill: parent
            anchors.topMargin: bar.height
            visible: bar.visible && root.shown.length === 0
            iconName: "search"
            title: "No matching sequences"
            SecondaryActionButton {
                text: "Clear filters"
                onClicked: {
                    filter.clear()
                    typeChoice.currentIndex = 0
                }
            }
        }
        EmptyState {
            anchors.fill: parent
            visible: !bar.visible
            iconName: "sequence"
            title: "No sequences loaded"
            text: "Import a FASTA, FASTQ, GenBank or EMBL file, paste a sequence, or open a record from a database. Sequences stay loaded until you quit."
            SecondaryActionButton { text: "Paste sequence"; onClicked: Workspace.pasteSequenceRequested() }
            SecondaryActionButton { text: "Explore databases"; onClicked: appController.navigate("Database Explorer") }
        }
    }

    FloatingInspector {
        id: inspector
        readonly property var record: root.detailed || ({ sequence: "" })

        anchors.right: parent.right
        height: parent.height
        open: root.selected !== null
        title: record.title || record.name || ""
        subtitle: record.title && String(record.accession || "").indexOf(record.name) !== 0 ? record.name : ""
        onClosed: Workspace.selectedSequence = -1

        MetadataPanel {
            width: parent.width
            entries: [
                { label: "Accession", value: inspector.record.accession, mono: true },
                { label: "Organism", value: inspector.record.organism },
                { label: "Type", value: inspector.record.type ? inspector.record.type + (inspector.record.typeInferred ? " (from its letters)" : "") : "" },
                { label: "Length", value: Bio.lengthText(inspector.record.length, inspector.record.type) },
                { label: "Composition", value: root.composition, optional: true },
                { label: "Source", value: inspector.record.source, optional: true },
                { label: "Format", value: inspector.record.format },
                { label: "Loaded from", value: inspector.record.origin, optional: true },
                { label: "File quality", optional: true, value: inspector.record.quality
                    ? "Mean Q" + Number(inspector.record.quality.meanQuality).toFixed(1) + " over " + Bio.plural(inspector.record.quality.readCount, "read") : "" }
            ]
        }
        Column {
            width: parent.width
            spacing: 6
            Text {
                text: "Preview"
                font.pixelSize: Theme.fontSizeLabel
                color: Theme.subtleTextColor
            }
            Rectangle {
                width: parent.width
                height: 168
                radius: Theme.radiusControl
                color: Theme.surfaceSecondary
                border.width: 1
                border.color: Theme.borderColor
                SequenceView {
                    anchors.fill: parent
                    fontSize: Theme.fontSizeCaption
                    edge: 8
                    sequence: inspector.record.sequence
                }
            }
        }

        footer: [
            PrimaryActionButton { text: "Analyse"; iconName: "analysis"; onClicked: Workspace.analyse(Workspace.selectedSequence) },
            SecondaryActionButton { text: "Copy FASTA"; onClicked: Workspace.copy(Bio.toFasta(inspector.record), "FASTA") },
            SecondaryActionButton { text: "Remove"; onClicked: Workspace.removeSequence(Workspace.selectedSequence) }
        ]
    }
}
