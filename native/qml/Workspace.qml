pragma Singleton
import QtQuick
import "js/Bio.js" as Bio

// Session state shared between sections: the sequences loaded in this window,
// hand-offs from one section to another, and requests to the shell.
Item {
    id: root

    // ------------------------------------------------------------
    // Shell
    // ------------------------------------------------------------
    property Item backdrop: null
    property int openDialogs: 0

    signal notified(string text, string tone)
    signal newProjectRequested()
    signal openProjectRequested()
    signal importSequenceRequested()
    signal pasteSequenceRequested()
    signal importDocumentRequested()
    signal recordTextRequested(var record)
    signal confirmRequested(string question, string explanation, string action, var callback)

    function notify(text, tone) { notified(text, tone || "good") }

    function copy(text, what) {
        appController.copyText(text)
        notify(what ? what + " copied" : "Copied")
    }

    // Section names as shown in the interface, which uses sentence case.
    function sectionLabel(section) { return section.charAt(0) + section.substring(1).toLowerCase() }

    // Wording that differs between macOS and the other desktop systems. Qt maps
    // "Ctrl" in a shortcut to the Command key on a Mac.
    readonly property bool onMac: Qt.platform.os === "osx"
    readonly property bool onWindows: Qt.platform.os === "windows"
    readonly property string showFolderLabel: onMac ? "Show in Finder" : onWindows ? "Show in File Explorer" : "Show folder"

    function shortcutHint(key) { return (onMac ? "⌘" : "Ctrl+") + key }
    function displayPath(path) { return onWindows ? path.replace(/\//g, "\\") : path }

    function showFolder(path) {
        if (!appController.openFolder(path))
            notify("The folder could not be opened.", "bad")
    }

    function openProject(directory) {
        if (appController.openProject(directory)) {
            notify("Opened " + appController.projectName)
            return true
        }
        notify(appController.projectError || "The project could not be opened.", "bad")
        return false
    }

    // ------------------------------------------------------------
    // Sequence engine: its calls answer synchronously through signals
    // ------------------------------------------------------------
    property var _answer: null

    function run(operation) {
        _answer = null
        sequenceAnalyzer[operation].apply(sequenceAnalyzer, Array.prototype.slice.call(arguments, 1))
        return _answer || { result: {}, error: "The sequence engine did not respond." }
    }

    Connections {
        target: sequenceAnalyzer
        function onFastaParsed(result, error) { root._answer = { result: result, error: error } }
        function onFastqParsed(result, error) { root._answer = { result: result, error: error } }
        function onGenBankParsed(result, error) { root._answer = { result: result, error: error } }
        function onEmblParsed(result, error) { root._answer = { result: result, error: error } }
        function onNucleotideSummarized(result, error) { root._answer = { result: result, error: error } }
        function onProteinSummarized(result, error) { root._answer = { result: result, error: error } }
        function onOrfsFound(result, error) { root._answer = { result: result, error: error } }
        function onGlobalAlignmentCompleted(result, error) { root._answer = { result: result, error: error } }
        function onLocalAlignmentCompleted(result, error) { root._answer = { result: result, error: error } }
        function onMotifFound(result, error) { root._answer = { result: result, error: error } }
    }

    // ------------------------------------------------------------
    // Loaded sequences
    // ------------------------------------------------------------
    property var sequences: []
    property int selectedSequence: -1   // uid, so it survives sorting and removal
    property int _nextUid: 1

    function sequenceByUid(uid) {
        return sequences.filter(function (s) { return s.uid === uid })[0] || null
    }

    // Parses text and adds its records. Returns { added, error }.
    function importText(text, format, origin) {
        var kind = format && format !== "Detect automatically" ? format : Bio.detectFormat(text)
        if (!text.trim().length)
            return { added: 0, error: "There is no text to import." }
        if (!kind.length)
            return { added: 0, error: "This text is not recognised as FASTA, FASTQ, GenBank, EMBL or a plain sequence." }

        var parser = { "FASTA": "parseFasta", "FASTQ": "parseFastq", "GenBank": "parseGenBank", "EMBL": "parseEmbl", "Plain sequence": "parseFasta" }[kind]
        var answer = run(parser, kind === "Plain sequence" ? ">Untitled sequence\n" + text.replace(/[\s\d]/g, "").toUpperCase() : text)
        var records = answer.result.records || []
        if (answer.error.length || !records.length)
            return { added: 0, error: answer.error.length ? answer.error : "No sequence records were found in this text." }

        var details = kind === "GenBank" ? Bio.parseGenBankText(text) : kind === "EMBL" ? Bio.parseEmblText(text) : []
        var quality = answer.result.qualitySummary || null
        var added = records.map(function (record, i) {
            var row = Bio.normalise(record, kind, details.length === records.length ? details[i] : null, origin)
            row.uid = root._nextUid++
            row.quality = quality
            return row
        })
        sequences = added.concat(sequences)
        selectedSequence = added[0].uid
        appController.recordActivity("sequence",
            added.length === 1 ? (added[0].accession || added[0].name) : Bio.plural(added.length, "sequence"),
            added.length === 1 ? Bio.lengthText(added[0].length, added[0].type) + " · " + (origin || kind) : (origin || kind),
            "Sequence Explorer")
        return { added: added.length, error: "" }
    }

    function importFile(url) {
        var file = sequenceAnalyzer.readSequenceFile(url)
        if (file.error) {
            notify(file.error, "bad")
            return false
        }
        return reportImport(importText(file.text, "", file.fileName))
    }

    function reportImport(outcome) {
        if (outcome.error.length) {
            notify(outcome.error, "bad")
            return false
        }
        notify("Imported " + Bio.plural(outcome.added, "sequence"))
        appController.navigate("Sequence Explorer")
        return true
    }

    function removeSequence(uid) {
        sequences = sequences.filter(function (s) { return s.uid !== uid })
        if (selectedSequence === uid)
            selectedSequence = -1
    }

    function clearSequences() {
        sequences = []
        selectedSequence = -1
    }

    // ------------------------------------------------------------
    // Hand-offs between sections; the receiving page clears them
    // ------------------------------------------------------------
    property int pendingAnalysis: -1
    property string pendingDatabaseTerm: ""
    property string pendingLiteratureTerm: ""
    property var pendingArticle: null
    property bool pendingDocuments: false

    function analyse(uid) {
        pendingAnalysis = uid
        appController.navigate("Sequence Analysis")
    }
    function searchDatabases(term) {
        pendingDatabaseTerm = term
        appController.navigate("Database Explorer")
    }
    function searchLiterature(term) {
        pendingLiteratureTerm = term
        appController.navigate("Literature Research")
    }
    function readArticle(paper) {
        pendingArticle = paper
        appController.navigate("Paper Reader")
    }
    function showDocuments() {
        pendingDocuments = true
        appController.navigate("Paper Reader")
    }

    // ------------------------------------------------------------
    // Project library. Opening it adds the library tables to an older project
    // (after a backup), so that waits until something actually needs them.
    // ------------------------------------------------------------
    property string libraryDirectory: ""
    signal libraryChanged()

    function ensureLibrary() {
        if (!appController.isProjectOpen)
            return "Open a project first."
        if (libraryDirectory === appController.projectDirectory)
            return ""
        if (!projectLibrary.openProject(appController.projectDirectory))
            return projectLibrary.lastError() || "The project library could not be opened."
        libraryDirectory = appController.projectDirectory
        return ""
    }

    Connections {
        target: appController
        function onProjectChanged() {
            if (root.libraryDirectory.length && root.libraryDirectory !== appController.projectDirectory) {
                projectLibrary.closeProject()
                root.libraryDirectory = ""
            }
        }
    }

    function saveCitation(paper) {
        var problem = ensureLibrary()
        if (!problem.length) {
            if (projectLibrary.listCitations().some(function (c) {
                return (paper.pmid && c.pmid === paper.pmid) || (paper.doi && c.doi === paper.doi)
            })) {
                notify("Already in the citations of " + appController.projectName)
                return true
            }
            var fields = { title: paper.title, authors: paper.authors || "", journal: paper.journal || "",
                           doi: paper.doi || "", pmid: paper.pmid || "" }
            if (paper.year)
                fields.year = paper.year
            if (projectLibrary.addCitation(fields) > 0) {
                notify("Citation saved to " + appController.projectName)
                libraryChanged()
                return true
            }
            problem = projectLibrary.lastError() || "The citation could not be saved."
        }
        notify(problem, "bad")
        return false
    }
}
