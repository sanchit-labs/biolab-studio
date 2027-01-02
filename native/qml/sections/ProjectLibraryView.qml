import QtQuick
import QtQuick.Controls.Basic
import BioLabStudio
import "../js/Bio.js" as Bio

// Documents, notes and citations kept with the open project.
Item {
    id: root

    property string section: "Documents"
    property string problem: ""
    property bool ready: false
    property var documents: []
    property var notes: []
    property var citations: []
    property int currentDocument: -1
    property int currentCitation: -1
    property int editing: -1    // id of the note being edited

    readonly property var selectedDocument: documents[currentDocument] || null
    readonly property var selectedCitation: citations[currentCitation] || null
    property var detailed: null
    onSelectedCitationChanged: if (selectedCitation) detailed = selectedCitation
    onSectionChanged: if (visible) refresh()
    onVisibleChanged: if (visible) refresh()
    Component.onCompleted: if (visible) refresh()

    function refresh() {
        problem = appController.isProjectOpen ? Workspace.ensureLibrary() : ""
        ready = appController.isProjectOpen && !problem.length
        documents = ready ? projectLibrary.listDocuments() : []
        notes = ready ? projectLibrary.listNotes("project", "") : []
        citations = ready ? projectLibrary.listCitations() : []
        currentDocument = Math.min(currentDocument, documents.length - 1)
        currentCitation = -1
    }
    // Reports a failed library call; true when it worked.
    function settle(worked) {
        if (!worked)
            Workspace.notify(projectLibrary.lastError() || "The project library did not accept this change.", "bad")
        refresh()
        return worked
    }
    function addNote() {
        if (note.text.trim().length && settle(projectLibrary.addNote("project", "", note.text.trim()) > 0))
            note.text = ""
    }

    Connections {
        target: appController
        function onProjectChanged() {
            root.editing = -1
            root.currentDocument = -1
            // Another tab may be showing; the library opens when this one does.
            if (root.visible) Qt.callLater(root.refresh)
            else root.ready = false
        }
    }
    Connections {
        target: Workspace
        function onLibraryChanged() { if (root.visible) root.refresh() }
    }

    CitationDialog { id: citationDialog }

    component Bar: Item {
        property string text: ""
        default property alias actions: row.data
        width: parent.width
        height: 50
        Text {
            x: 16
            width: row.x - x - 10
            anchors.verticalCenter: parent.verticalCenter
            text: parent.text
            font.pixelSize: Theme.fontSizeLabel
            color: Theme.subtleTextColor
            elide: Text.ElideRight
        }
        Row {
            id: row
            anchors.right: parent.right
            anchors.rightMargin: 10
            anchors.verticalCenter: parent.verticalCenter
            spacing: Theme.spacingSmall
        }
        Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: 1; color: Theme.borderColor }
    }

    // ------------------------------------------------------------
    // No library to show
    // ------------------------------------------------------------
    ContentCard {
        anchors.fill: parent
        padding: 0
        visible: !root.ready

        EmptyState {
            anchors.fill: parent
            iconName: "folder"
            title: root.problem.length ? "The project library could not be opened" : "No project open"
            text: root.problem.length ? root.problem : "Documents, notes and citations are kept with a project. Open one to see or add them."
            PrimaryActionButton { visible: !root.problem.length; text: "Open project"; onClicked: Workspace.openProjectRequested() }
            SecondaryActionButton { visible: !root.problem.length; text: "Create project"; onClicked: Workspace.newProjectRequested() }
            SecondaryActionButton { visible: root.problem.length > 0; text: "Try again"; onClicked: root.refresh() }
        }
    }

    // ------------------------------------------------------------
    // Documents
    // ------------------------------------------------------------
    ContentCard {
        anchors.fill: parent
        padding: 0
        visible: root.ready && root.section === "Documents"

        Bar {
            id: documentBar
            visible: root.documents.length > 0
            text: Bio.plural(root.documents.length, "document") + ". PDFs open in your default viewer."
            SecondaryActionButton {
                text: "Open"
                iconName: "external"
                enabled: root.selectedDocument !== null
                onClicked: root.openDocument(root.selectedDocument)
            }
            SecondaryActionButton {
                text: "Remove"
                enabled: root.selectedDocument !== null
                onClicked: {
                    var id = root.selectedDocument.id
                    Workspace.confirmRequested("Remove “" + root.selectedDocument.title + "”?",
                        "It is taken off this list. The copied PDF stays in the project folder.", "Remove",
                        function () { root.settle(projectLibrary.deleteDocument(id)) })
                }
            }
            PrimaryActionButton { text: "Import PDF"; iconName: "import"; onClicked: Workspace.importDocumentRequested() }
        }
        DataTable {
            anchors.fill: parent
            anchors.topMargin: documentBar.height
            visible: root.documents.length > 0
            rows: root.documents
            currentRow: root.currentDocument
            onPicked: function (row) { root.currentDocument = row }
            onActivated: function (row) { root.openDocument(rows[row]) }
            columns: [
                { title: "Title", key: "title", fill: 1.4 },
                { title: "Imported from", key: "originalPath", fill: 1, quiet: true, hideBelow: 640, format: function (r) { return Workspace.displayPath(r.originalPath) } },
                { title: "Added", key: "importedAt", width: 130, format: function (r) { return Bio.relativeDate(r.importedAt) } }
            ]
        }
        EmptyState {
            anchors.fill: parent
            visible: root.documents.length === 0
            iconName: "paper"
            title: "No documents yet"
            text: "PDFs are copied into the project and open in your default viewer."
            PrimaryActionButton { text: "Import PDF"; onClicked: Workspace.importDocumentRequested() }
        }
    }
    function openDocument(document) {
        if (projectLibrary.openDocumentExternally(document.id))
            appController.recordActivity("paper", document.title, "PDF document", "Paper Reader")
        else
            Workspace.notify(projectLibrary.lastError() || "The document could not be opened.", "bad")
    }

    // ------------------------------------------------------------
    // Notes
    // ------------------------------------------------------------
    ContentCard {
        anchors.left: parent.left
        anchors.right: composer.left
        anchors.rightMargin: Theme.shellMargin
        height: parent.height
        padding: 0
        visible: root.ready && root.section === "Notes"

        EmptyState {
            anchors.fill: parent
            visible: root.notes.length === 0
            iconName: "note"
            title: "No notes yet"
            text: "Notes written here are saved in the project."
        }
        ListView {
            id: noteList
            anchors.fill: parent
            anchors.margins: 1
            clip: true
            model: root.notes
            boundsBehavior: Flickable.StopAtBounds
            ScrollBar.vertical: AppScrollBar {}

            delegate: Item {
                id: entry
                required property var modelData
                required property int index
                readonly property bool open: root.editing === modelData.id
                width: noteList.width
                height: words.height + 24 + (open ? editor.height + 46 : body.implicitHeight) + 8

                Text {
                    id: words
                    x: 16
                    y: 12
                    text: Bio.relativeDate(entry.modelData.updatedAt || entry.modelData.createdAt)
                    font.pixelSize: Theme.fontSizeLabel
                    color: Theme.subtleTextColor
                }
                Row {
                    anchors.right: parent.right
                    anchors.rightMargin: 10
                    y: 6
                    visible: !entry.open
                    ActionButton {
                        height: 26
                        text: "Edit"
                        font.pixelSize: Theme.fontSizeLabel
                        ink: Theme.forestColor
                        onClicked: {
                            editor.text = entry.modelData.body
                            root.editing = entry.modelData.id
                            editor.textArea.forceActiveFocus()
                            editor.textArea.cursorPosition = editor.textArea.length
                        }
                    }
                    ActionButton {
                        height: 26
                        text: "Delete"
                        font.pixelSize: Theme.fontSizeLabel
                        ink: Theme.subtleTextColor
                        onClicked: {
                            var id = entry.modelData.id
                            Workspace.confirmRequested("Delete this note?", "It is removed from the project. This cannot be undone.", "Delete",
                                function () { root.settle(projectLibrary.deleteNote(id)) })
                        }
                    }
                }
                TextEdit {
                    id: body
                    x: 16
                    y: words.y + words.height + 8
                    width: parent.width - 32
                    visible: !entry.open
                    text: entry.modelData.body
                    readOnly: true
                    selectByMouse: true
                    textFormat: TextEdit.PlainText
                    wrapMode: TextEdit.Wrap
                    font.pixelSize: 14
                    color: Theme.textColor
                    selectionColor: Theme.pastelGreen
                    selectedTextColor: Theme.textColor
                }
                CodeArea {
                    id: editor
                    x: 16
                    y: body.y
                    width: parent.width - 32
                    height: 120
                    mono: false
                    visible: entry.open
                }
                Row {
                    x: 16
                    y: editor.y + editor.height + 8
                    visible: entry.open
                    spacing: Theme.spacingSmall
                    PrimaryActionButton {
                        text: "Save"
                        enabled: editor.text.trim().length > 0
                        onClicked: {
                            root.editing = -1
                            root.settle(projectLibrary.updateNote(entry.modelData.id, editor.text.trim()))
                        }
                    }
                    SecondaryActionButton { text: "Cancel"; onClicked: root.editing = -1 }
                }
                Rectangle {
                    x: 16
                    width: parent.width - 32
                    anchors.bottom: parent.bottom
                    height: 1
                    color: Theme.borderColor
                    visible: entry.index < noteList.count - 1
                }
            }
        }
    }
    ContentCard {
        id: composer
        anchors.right: parent.right
        width: Theme.inspectorWidth
        visible: root.ready && root.section === "Notes"

        Column {
            width: parent.width
            spacing: 12
            CardHeader { width: parent.width; title: "New note" }
            CodeArea {
                id: note
                width: parent.width
                height: 150
                mono: false
                placeholderText: "Observations, decisions, things to check"
            }
            PrimaryActionButton { text: "Add note"; enabled: note.text.trim().length > 0; onClicked: root.addNote() }
        }
    }

    // ------------------------------------------------------------
    // Citations
    // ------------------------------------------------------------
    ContentCard {
        anchors.left: parent.left
        anchors.right: citation.left
        height: parent.height
        padding: 0
        visible: root.ready && root.section === "Citations"

        Bar {
            id: citationBar
            visible: root.citations.length > 0
            text: Bio.plural(root.citations.length, "citation")
            PrimaryActionButton { text: "Add citation"; iconName: "plus"; onClicked: citationDialog.begin() }
        }
        DataTable {
            anchors.fill: parent
            anchors.topMargin: citationBar.height
            visible: root.citations.length > 0
            rows: root.citations
            currentRow: root.currentCitation
            onPicked: function (row) { root.currentCitation = row }
            columns: [
                { title: "Title", key: "title", fill: 1.8 },
                { title: "Authors", key: "authors", fill: 1 },
                { title: "Journal", key: "journal", fill: 0.9, quiet: true, hideBelow: 640 },
                { title: "Year", key: "year", width: 48, format: function (r) { return r.year || "" } }
            ]
        }
        EmptyState {
            anchors.fill: parent
            visible: root.citations.length === 0
            iconName: "bookmark"
            title: "No citations yet"
            text: "Save one from Literature research, or enter the details yourself."
            PrimaryActionButton { text: "Add citation"; onClicked: citationDialog.begin() }
            SecondaryActionButton { text: "Search literature"; onClicked: appController.navigate("Literature Research") }
        }
    }
    FloatingInspector {
        id: citation
        readonly property var record: root.detailed || ({})
        readonly property string source: record.doi ? "https://doi.org/" + record.doi
            : record.pmid ? "https://pubmed.ncbi.nlm.nih.gov/" + record.pmid + "/" : ""

        anchors.right: parent.right
        height: parent.height
        open: root.ready && root.section === "Citations" && root.selectedCitation !== null
        title: record.title || ""
        onClosed: root.currentCitation = -1

        MetadataPanel {
            width: parent.width
            labelWidth: 78
            entries: [
                { label: "Authors", value: citation.record.authors },
                { label: "Journal", value: citation.record.journal },
                { label: "Year", value: citation.record.year || "" },
                { label: "DOI", value: citation.record.doi, mono: true, optional: true, link: "https://doi.org/" + citation.record.doi },
                { label: "PMID", value: citation.record.pmid, mono: true, optional: true, link: "https://pubmed.ncbi.nlm.nih.gov/" + citation.record.pmid + "/" },
                { label: "Accession", value: citation.record.accession, mono: true, optional: true },
                { label: "Saved", value: Bio.relativeDate(citation.record.addedAt) }
            ]
        }
        footer: [
            SecondaryActionButton {
                text: "Copy"
                iconName: "copy"
                onClicked: {
                    var r = citation.record
                    Workspace.copy([r.authors, r.title, [r.journal, r.year || ""].filter(Boolean).join(" "), r.doi ? "doi:" + r.doi : ""]
                        .filter(Boolean).map(function (t) { return t.replace(/\.$/, "") }).join(". ") + ".", "Citation")
                }
            },
            SecondaryActionButton {
                visible: citation.source.length > 0
                text: "Open"
                iconName: "external"
                onClicked: Qt.openUrlExternally(citation.source)
            },
            SecondaryActionButton {
                text: "Delete"
                onClicked: {
                    var id = citation.record.id
                    Workspace.confirmRequested("Delete this citation?", "It is removed from the project. This cannot be undone.", "Delete",
                        function () { root.settle(projectLibrary.deleteCitation(id)) })
                }
            }
        ]
    }
}
