import QtQuick
import BioLabStudio
import "../js/Bio.js" as Bio

WorkPage {
    id: root

    // ------------------------------------------------------------
    // Input: a loaded sequence, or text typed here (uid -1)
    // ------------------------------------------------------------
    property int sourceUid: -1
    readonly property var record: sourceUid >= 0 ? Workspace.sequenceByUid(sourceUid) : null
    readonly property string sequence: record ? record.sequence : Bio.cleanSequence(input.text)
    readonly property string type: record ? record.type
        : typeChoice.currentIndex > 0 ? typeChoice.model[typeChoice.currentIndex] : Bio.inferType(sequence)
    readonly property bool nucleotide: type === "DNA" || type === "RNA"
    readonly property string name: record ? record.accession || record.name : "Typed sequence"

    readonly property var sources: [{ text: "Typed sequence", uid: -1 }].concat(Workspace.sequences.map(function (s) {
        return { text: (s.accession || s.name) + (s.title ? "  " + s.title : ""), uid: s.uid }
    }))

    // The widest matrix the aligner may build: it holds one integer per cell
    // and runs on the interface thread.
    readonly property real largestAlignment: 50e6

    // ------------------------------------------------------------
    // Results, cleared whenever the input changes
    // ------------------------------------------------------------
    property var summary: null
    property var converted: null    // { sequence, type, title }
    property var orfs: null
    property int currentOrf: -1
    property var motif: null        // { positions, length }
    property int currentMatch: 0
    property var alignment: null
    property string problem: ""
    property var _job: null
    readonly property bool busy: _job !== null

    onSequenceChanged: reset()
    onTypeChanged: reset()
    onRecordChanged: if (sourceUid >= 0 && !record) sourceUid = -1

    function reset() {
        converted = null
        orfs = null
        currentOrf = -1
        motif = null
        alignment = null
        problem = ""
        summaryDelay.restart()
    }

    Timer {
        id: summaryDelay
        interval: 120
        onTriggered: {
            if (!root.sequence.length) {
                root.summary = null
                return
            }
            var answer = Workspace.run(root.nucleotide ? "summarizeNucleotide" : "summarizeProtein", root.sequence)
            root.summary = answer.error.length ? null : answer.result
        }
    }

    // Lets the busy state appear before a long calculation holds the thread.
    function start(job) {
        problem = ""
        _job = job
        jobDelay.start()
    }
    Timer {
        id: jobDelay
        interval: 40
        onTriggered: {
            root._job()
            root._job = null
        }
    }

    function finish(answer, title, detail) {
        if (answer.error.length) {
            problem = answer.error
            return false
        }
        appController.recordActivity("analysis", title, detail, "Sequence Analysis")
        return true
    }

    function convert() {
        var rna = type === "RNA"
        var result
        switch (operation.currentIndex) {
        case 0: result = { sequence: sequenceAnalyzer.transcribe(sequence), type: "RNA", title: "Transcript" }; break
        case 1: result = { sequence: sequenceAnalyzer.complement(sequence, rna), type: type, title: "Complement" }; break
        case 2: result = { sequence: sequenceAnalyzer.reverseComplement(sequence, rna), type: type, title: "Reverse complement" }; break
        default: result = { sequence: sequenceAnalyzer.translate(sequence, frame.currentIndex), type: "Protein",
                            title: "Translation, frame " + (frame.currentIndex + 1) }
        }
        if (!result.sequence.length) {
            problem = "The sequence is too short for this frame."
            return
        }
        converted = result
        finish({ error: "" }, result.title, name + " · " + Bio.lengthText(result.sequence.length, result.type))
    }

    function searchOrfs() {
        var answer = Workspace.run("findOrfs", sequence, minimum.value)
        if (!finish(answer, "ORF search", name + " · " + Bio.plural((answer.result.orfs || []).length, "reading frame")))
            return
        orfs = (answer.result.orfs || []).map(function (o) {
            o.residues = o.proteinSequence.length
            return o
        })
        currentOrf = orfs.length ? 0 : -1
    }

    function searchMotif() {
        var wanted = motifField.text.replace(/\s/g, "").toUpperCase()
        var answer = Workspace.run("findMotif", sequence, wanted)
        if (!finish(answer, "Motif search", name + " · " + wanted + " · " + Bio.plural(answer.result.count || 0, "match", "matches")))
            return
        motif = { positions: answer.result.positions || [], length: wanted.length }
        currentMatch = 0
        showMatch(0)
    }
    function showMatch(index) {
        if (!motif || !motif.positions.length)
            return
        currentMatch = (index + motif.positions.length) % motif.positions.length
        matches.reveal(motif.positions[currentMatch])
    }

    function align() {
        var other = second.sequence
        if (sequence.length * other.length > largestAlignment) {
            problem = "These sequences are too long to align here. Their lengths multiplied together must stay under "
                    + Bio.groupDigits(largestAlignment) + "; try a shorter region."
            return
        }
        var local = mode.currentIndex === 1
        var answer = Workspace.run(local ? "alignLocal" : "alignGlobal", sequence, other)
        var columns = (answer.result.alignedA || "").length
        if (!answer.error.length && !columns) {
            problem = "No similar region was found."
            return
        }
        if (finish(answer, local ? "Local alignment" : "Global alignment",
                   name + " and " + second.name + " · " + (100 * answer.result.identity).toFixed(1) + "% identity"))
            alignment = answer.result
    }

    function keep(title, sequence) {
        var id = (record ? name.replace(/\s+/g, "_") : "typed") + "_" + title.toLowerCase().replace(/[^a-z0-9]+/g, "_")
        Workspace.reportImport(Workspace.importText(">" + id + " " + title + " of " + (record ? name : "typed sequence") + "\n" + sequence, "FASTA", "Sequence Analysis"))
    }

    function takeHandOff() {
        if (Workspace.pendingAnalysis < 0)
            return
        sourceUid = Workspace.pendingAnalysis
        Workspace.pendingAnalysis = -1
    }
    Connections {
        target: Workspace
        function onPendingAnalysisChanged() { root.takeHandOff() }
    }
    Component.onCompleted: takeHandOff()

    title: "Sequence analysis"
    description: appController.sectionDescription

    component Caption: Text {
        font.pixelSize: Theme.fontSizeLabel
        color: Theme.subtleTextColor
    }
    component Divider: Rectangle {
        width: parent ? parent.width : 0
        height: 1
        color: Theme.borderColor
    }
    // One analysis: a row of controls above its result.
    component Tool: Item {
        id: tool
        property int position: 0
        property bool nucleotideOnly: false
        property string need: ""
        property alias controls: controlRow.data
        default property alias result: area.data
        readonly property bool usable: !nucleotideOnly || root.nucleotide

        anchors.fill: parent
        visible: root.sequence.length > 0 && tabs.currentIndex === position

        Item {
            anchors.fill: parent
            visible: tool.usable

            Row {
                id: controlRow
                x: 16
                y: 14
                height: visible ? Theme.controlHeight : 0
                visible: children.length > 0
                spacing: 8
            }
            InlineMessage {
                id: trouble
                x: 16
                width: parent.width - 32
                anchors.top: controlRow.bottom
                anchors.topMargin: visible ? 12 : 0
                text: root.problem
            }
            Item {
                id: area
                anchors.top: trouble.bottom
                anchors.topMargin: 14
                anchors.bottom: parent.bottom
                width: parent.width
            }
        }
        EmptyState {
            anchors.fill: parent
            visible: !tool.usable
            iconName: "analysis"
            title: "Needs a DNA or RNA sequence"
            text: tool.need
        }
    }

    // ------------------------------------------------------------
    // Input pane
    // ------------------------------------------------------------
    ContentCard {
        id: inputPane
        width: Math.round(Math.min(400, parent.width * 0.37))
        height: parent.height
        padding: 0

        GlassDropdown {
            id: sourceChoice
            x: 10
            y: 10
            width: parent.width - 20
            label: "Sequence to analyse"
            textRole: "text"
            model: root.sources
            currentIndex: Math.max(0, root.sources.findIndex(function (s) { return s.uid === root.sourceUid }))
            onActivated: function (index) {
                root.sourceUid = root.sources[index].uid
                currentIndex = Qt.binding(function () { return Math.max(0, root.sources.findIndex(function (s) { return s.uid === root.sourceUid })) })
            }
        }
        CodeArea {
            id: input
            x: 10
            anchors.top: sourceChoice.bottom
            anchors.topMargin: 10
            anchors.bottom: inputFooter.top
            width: parent.width - 20
            visible: !root.record
            placeholderText: "Type or paste a DNA, RNA or protein sequence"
        }
        Rectangle {
            x: 10
            anchors.top: sourceChoice.bottom
            anchors.topMargin: 10
            anchors.bottom: inputFooter.top
            width: parent.width - 20
            visible: !!root.record
            radius: Theme.radiusControl
            color: Theme.surfaceSecondary
            border.width: 1
            border.color: Theme.borderColor
            SequenceView {
                anchors.fill: parent
                anchors.margins: 1
                edge: 10
                sequence: root.record ? root.record.sequence : ""
            }
        }
        Item {
            id: inputFooter
            anchors.bottom: parent.bottom
            x: 16
            width: parent.width - 32
            height: 50

            Caption {
                anchors.verticalCenter: parent.verticalCenter
                text: !root.sequence.length ? "No sequence yet"
                    : Bio.lengthText(root.sequence.length, root.type) + "  ·  " + root.type
                    + (!root.record && typeChoice.currentIndex === 0 ? " (detected)" : "")
            }
            GlassDropdown {
                id: typeChoice
                anchors.right: parent.right
                anchors.rightMargin: -6
                anchors.verticalCenter: parent.verticalCenter
                width: 112
                visible: !root.record
                label: "Molecule type"
                model: ["Detect type", "DNA", "RNA", "Protein"]
            }
        }
    }

    // ------------------------------------------------------------
    // Results pane
    // ------------------------------------------------------------
    ContentCard {
        anchors.left: inputPane.right
        anchors.leftMargin: Theme.shellMargin
        anchors.right: parent.right
        height: parent.height
        padding: 0

        SegmentedTabs {
            id: tabs
            x: 10
            y: 10
            tabs: ["Composition", "Convert", "ORFs", "Motif", "Alignment"]
            onPicked: root.problem = ""
        }
        Divider { id: tabLine; y: 50 }

        Item {
            anchors.fill: parent
            anchors.topMargin: 51

            EmptyState {
                anchors.fill: parent
                visible: !root.sequence.length
                iconName: "analysis"
                title: "Add a sequence to begin"
                text: "Type or paste one on the left, or choose a sequence already loaded in this session."
                SecondaryActionButton { text: "Import file"; onClicked: Workspace.importSequenceRequested() }
            }

            // Composition
            Tool {
                position: 0

                Column {
                    x: 16
                    width: Math.min(parent.width - 32, 520)
                    visible: root.summary !== null
                    spacing: 18

                    MetadataPanel {
                        width: parent.width
                        labelWidth: 110
                        entries: !root.summary ? [] : root.nucleotide ? [
                            { label: "Length", value: Bio.lengthText(root.summary.length, root.type) },
                            { label: "GC content", value: (100 * root.summary.gcContent).toFixed(2) + "%" }
                        ] : [
                            { label: "Length", value: Bio.lengthText(root.summary.length, "Protein") },
                            { label: "Stop symbols", value: Bio.groupDigits(root.summary.countStopCodons || 0) }
                        ]
                    }
                    Column {
                        width: parent.width
                        spacing: 9
                        visible: root.nucleotide

                        Repeater {
                            model: !root.summary || !root.nucleotide ? [] : [
                                { base: "A", count: root.summary.countA }, { base: "C", count: root.summary.countC },
                                { base: "G", count: root.summary.countG }, { base: /U/i.test(root.sequence) ? "U" : "T", count: root.summary.countT },
                                { base: "Other", count: root.summary.countOther }
                            ].filter(function (b) { return b.base !== "Other" || b.count > 0 })

                            Item {
                                id: baseRow
                                required property var modelData
                                readonly property real share: modelData.count / Math.max(1, root.summary ? root.summary.length : 1)
                                width: parent.width
                                height: 18
                                Text {
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: baseRow.modelData.base
                                    font.family: baseRow.modelData.base.length === 1 ? Theme.fontFamilyMono : Qt.application.font.family
                                    font.pixelSize: Theme.fontSizeNormal
                                    color: Theme.textColor
                                }
                                Rectangle {
                                    id: track
                                    x: 48
                                    anchors.verticalCenter: parent.verticalCenter
                                    width: parent.width - x - 150
                                    height: 8
                                    radius: 4
                                    color: Theme.surfaceSecondary
                                    Rectangle {
                                        width: Math.max(baseRow.share > 0 ? 8 : 0, parent.width * baseRow.share)
                                        height: parent.height
                                        radius: 4
                                        color: baseRow.modelData.base === "Other" ? Theme.placeholderColor : Theme.accentColor
                                    }
                                }
                                Caption {
                                    anchors.right: parent.right
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: Bio.groupDigits(baseRow.modelData.count) + "  ·  " + (100 * baseRow.share).toFixed(1) + "%"
                                }
                            }
                        }
                    }
                }
            }

            // Convert
            Tool {
                position: 1
                nucleotideOnly: true
                need: "Transcription, complements and translation work on nucleotide sequences."
                controls: [
                    GlassDropdown {
                        id: operation
                        width: 180
                        label: "Conversion"
                        model: ["Transcribe to RNA", "Complement", "Reverse complement", "Translate to protein"]
                        onActivated: root.converted = null
                    },
                    GlassDropdown {
                        id: frame
                        width: 96
                        visible: operation.currentIndex === 3
                        label: "Reading frame"
                        model: ["Frame 1", "Frame 2", "Frame 3"]
                        onActivated: root.converted = null
                    },
                    PrimaryActionButton {
                        text: "Convert"
                        busy: root.busy
                        enabled: !root.busy && !(operation.currentIndex === 0 && root.type === "RNA")
                        onClicked: root.start(root.convert)
                    },
                    Caption {
                        height: parent.height
                        verticalAlignment: Text.AlignVCenter
                        visible: operation.currentIndex === 0 && root.type === "RNA"
                        text: "This sequence is already RNA."
                    }
                ]

                Item {
                    anchors.fill: parent
                    visible: root.converted !== null
                    Divider {}
                    Caption {
                        x: 16
                        height: 46
                        verticalAlignment: Text.AlignVCenter
                        text: root.converted ? root.converted.title + "  ·  " + Bio.lengthText(root.converted.sequence.length, root.converted.type) : ""
                    }
                    Row {
                        anchors.right: parent.right
                        anchors.rightMargin: 10
                        y: 8
                        spacing: 4
                        ActionButton { text: "Copy"; iconName: "copy"; iconInk: Theme.accentColor; onClicked: Workspace.copy(root.converted.sequence, "Sequence") }
                        ActionButton { text: "Keep as sequence"; iconName: "plus"; iconInk: Theme.accentColor; onClicked: root.keep(root.converted.title, root.converted.sequence) }
                    }
                    SequenceView {
                        anchors.fill: parent
                        anchors.topMargin: 40
                        sequence: root.converted ? root.converted.sequence : ""
                    }
                }
            }

            // Open reading frames
            Tool {
                position: 2
                nucleotideOnly: true
                need: "Open reading frames are found in nucleotide sequences."
                controls: [
                    Caption { height: parent.height; verticalAlignment: Text.AlignVCenter; text: "Minimum codons" },
                    NumberField { id: minimum; from: 1; to: 100000; value: 25; stepSize: 5; label: "Minimum codons, including the stop codon"; onAccepted: if (!root.busy) root.start(root.searchOrfs) },
                    PrimaryActionButton { text: "Find ORFs"; busy: root.busy; enabled: !root.busy; onClicked: root.start(root.searchOrfs) },
                    Caption {
                        height: parent.height
                        verticalAlignment: Text.AlignVCenter
                        text: root.orfs ? Bio.groupDigits(root.orfs.length) + " found" : ""
                    }
                ]

                Item {
                    id: orfResult
                    readonly property var orf: root.orfs && root.orfs[root.currentOrf] || null
                    anchors.fill: parent
                    visible: root.orfs !== null && root.orfs.length > 0
                    Divider {}

                    DataTable {
                        id: orfTable
                        y: 1
                        width: parent.width
                        height: Math.round(parent.height * 0.48)
                        rows: root.orfs || []
                        currentRow: root.currentOrf
                        onPicked: function (row) {
                            root.currentOrf = row
                            orfInSequence.reveal(rows[row].start)
                        }
                        columns: [
                            { title: "Strand", key: "strand", width: 56, format: function (r) { return r.strand === "+" ? "Plus" : "Minus" } },
                            { title: "Frame", key: "frame", width: 56, format: function (r) { return r.frame > 0 ? "+" + r.frame : "−" + -r.frame } },
                            { title: "Start", key: "start", fill: 1, align: "right", format: function (r) { return r.start ? Bio.groupDigits(r.start) : "" } },
                            { title: "End", key: "end", fill: 1, align: "right", format: function (r) { return r.end ? Bio.groupDigits(r.end) : "" } },
                            { title: "Protein length", key: "residues", fill: 1, align: "right", format: function (r) { return Bio.lengthText(r.residues, "Protein") } }
                        ]
                    }
                    Divider { anchors.top: orfTable.bottom }
                    Item {
                        anchors.top: orfTable.bottom
                        anchors.topMargin: 1
                        anchors.bottom: parent.bottom
                        width: parent.width

                        SegmentedTabs { id: orfTabs; x: 10; y: 8; tabs: ["Protein", "In sequence"] }
                        Row {
                            anchors.right: parent.right
                            anchors.rightMargin: 10
                            y: 8
                            spacing: 4
                            visible: orfTabs.currentIndex === 0
                            ActionButton { text: "Copy"; iconName: "copy"; iconInk: Theme.accentColor; onClicked: Workspace.copy(orfResult.orf.proteinSequence, "Protein sequence") }
                            ActionButton {
                                text: "Keep as sequence"
                                iconName: "plus"
                                iconInk: Theme.accentColor
                                onClicked: root.keep("ORF " + orfResult.orf.start + "-" + orfResult.orf.end, orfResult.orf.proteinSequence)
                            }
                        }
                        SequenceView {
                            anchors.fill: parent
                            anchors.topMargin: 42
                            visible: orfTabs.currentIndex === 0
                            sequence: orfResult.orf ? orfResult.orf.proteinSequence : ""
                        }
                        SequenceView {
                            id: orfInSequence
                            anchors.fill: parent
                            anchors.topMargin: 42
                            visible: orfTabs.currentIndex === 1
                            sequence: root.sequence
                            highlights: orfResult.orf ? [{ start: orfResult.orf.start, end: orfResult.orf.end }] : []
                        }
                    }
                }
                Caption {
                    x: 16
                    width: Math.min(parent.width - 32, 520)
                    visible: !orfResult.visible
                    lineHeight: 1.25
                    wrapMode: Text.WordWrap
                    text: root.orfs ? "No reading frame of this length runs from a start codon to a stop codon. Try a smaller minimum."
                        : "Searches all six frames for ATG to stop, using the standard genetic code. Every start codon is listed, so frames that share a stop codon appear more than once."
                }
            }

            // Motif
            Tool {
                position: 3
                controls: [
                    AppTextField {
                        id: motifField
                        width: 220
                        mono: true
                        placeholderText: root.nucleotide ? "Motif, such as TATAAA" : "Motif, such as RGD"
                        onTextChanged: root.motif = null
                        onAccepted: if (findMotif.enabled) root.start(root.searchMotif)
                    },
                    PrimaryActionButton {
                        id: findMotif
                        text: "Find motif"
                        busy: root.busy
                        enabled: !root.busy && motifField.text.trim().length > 0
                        onClicked: root.start(root.searchMotif)
                    }
                ]

                Item {
                    anchors.fill: parent
                    visible: root.motif !== null && root.motif.positions.length > 0
                    Divider {}
                    Caption {
                        x: 16
                        height: 46
                        verticalAlignment: Text.AlignVCenter
                        text: !root.motif || !root.motif.positions.length ? ""
                            : "Match " + Bio.groupDigits(root.currentMatch + 1) + " of " + Bio.groupDigits(root.motif.positions.length)
                            + "  ·  position " + Bio.groupDigits(root.motif.positions[root.currentMatch])
                    }
                    Row {
                        anchors.right: parent.right
                        anchors.rightMargin: 10
                        y: 9
                        visible: root.motif !== null && root.motif.positions.length > 1
                        IconButton { iconName: "chevron-up"; label: "Previous match"; onClicked: root.showMatch(root.currentMatch - 1) }
                        IconButton { iconName: "chevron-down"; label: "Next match"; onClicked: root.showMatch(root.currentMatch + 1) }
                    }
                    SequenceView {
                        id: matches
                        anchors.fill: parent
                        anchors.topMargin: 40
                        sequence: root.sequence
                        highlights: !root.motif ? [] : root.motif.positions.map(function (p) { return { start: p, end: p + root.motif.length - 1 } })
                    }
                }
                Caption {
                    x: 16
                    width: Math.min(parent.width - 32, 520)
                    visible: !root.motif || !root.motif.positions.length
                    lineHeight: 1.25
                    wrapMode: Text.WordWrap
                    text: root.motif ? "This motif does not occur in the sequence."
                        : "Finds every exact occurrence, including overlapping ones, on the strand shown. Ambiguity codes are matched literally."
                }
            }

            // Alignment
            Tool {
                position: 4
                controls: [
                    GlassDropdown {
                        id: secondChoice
                        width: Math.min(220, root.width * 0.2)
                        label: "Second sequence"
                        textRole: "text"
                        model: root.sources
                        onModelChanged: currentIndex = 0
                        onActivated: root.alignment = null
                    },
                    SegmentedTabs { id: mode; tabs: ["Global", "Local"]; onPicked: root.alignment = null },
                    PrimaryActionButton {
                        text: "Align"
                        busy: root.busy
                        enabled: !root.busy && second.sequence.length > 0
                        onClicked: root.start(root.align)
                    }
                ]

                QtObject {
                    id: second
                    readonly property var record: secondChoice.currentIndex > 0 && root.sources[secondChoice.currentIndex]
                        ? Workspace.sequenceByUid(root.sources[secondChoice.currentIndex].uid) : null
                    readonly property string sequence: record ? record.sequence : Bio.cleanSequence(secondInput.text)
                    readonly property string name: record ? record.accession || record.name : "typed sequence"
                    onSequenceChanged: root.alignment = null
                }
                CodeArea {
                    id: secondInput
                    x: 16
                    width: parent.width - 32
                    height: 84
                    visible: !second.record
                    placeholderText: "Type or paste the sequence to compare"
                }
                Caption {
                    id: secondName
                    x: 16
                    width: parent.width - 32
                    visible: !!second.record
                    text: second.record ? (second.record.title || second.record.name) + "  ·  " + Bio.lengthText(second.record.length, second.record.type) : ""
                    textFormat: Text.PlainText
                    elide: Text.ElideRight
                }
                Item {
                    y: secondInput.visible ? secondInput.height + 14 : secondName.height + 14
                    width: parent.width
                    height: parent.height - y

                    Item {
                        anchors.fill: parent
                        visible: root.alignment !== null
                        Divider {}
                        Caption {
                            x: 16
                            height: 42
                            width: parent.width - 32
                            verticalAlignment: Text.AlignVCenter
                            elide: Text.ElideRight
                            text: {
                                if (!root.alignment)
                                    return ""
                                var gaps = (root.alignment.alignedA + root.alignment.alignedB).split("-").length - 1
                                return (100 * root.alignment.identity).toFixed(1) + "% identity outside gaps  ·  score " + root.alignment.score
                                     + "  ·  " + Bio.plural(root.alignment.alignedA.length, "column") + "  ·  " + Bio.plural(gaps, "gap position")
                            }
                        }
                        Divider { y: 42 }
                        AlignmentView {
                            anchors.fill: parent
                            anchors.topMargin: 43
                            first: root.alignment ? root.alignment.alignedA : ""
                            second: root.alignment ? root.alignment.alignedB : ""
                        }
                    }
                    Caption {
                        x: 16
                        width: Math.min(parent.width - 32, 520)
                        visible: root.alignment === null
                        lineHeight: 1.25
                        wrapMode: Text.WordWrap
                        text: mode.currentIndex === 0 ? "Aligns both sequences from end to end (Needleman–Wunsch).\nMatch +1, mismatch −1, gap −2."
                                                      : "Finds the most similar region of the two sequences (Smith–Waterman).\nMatch +1, mismatch −1, gap −2."
                    }
                }
            }
        }
    }
}
