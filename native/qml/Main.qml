import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Dialogs

ApplicationWindow {
    id: window

    property bool sidebarCollapsed: width < 1120
    property bool sidebarChosen: false

    // Room the system frame takes around the window's content. Windows adds a
    // resize border at each side and has a taller title bar than macOS.
    readonly property int frameWidth: Workspace.onWindows ? 16 : 0
    readonly property int frameHeight: Workspace.onWindows ? 32 : 28

    visible: true
    width: Math.min(1360, Screen.desktopAvailableWidth - frameWidth)
    height: Math.min(860, Screen.desktopAvailableHeight - frameHeight)
    // A small screen, or a large display scale, leaves less room than the
    // usual minimum, and the window must still fit above the taskbar.
    minimumWidth: Math.min(1000, Screen.desktopAvailableWidth - frameWidth)
    minimumHeight: Math.min(640, Screen.desktopAvailableHeight - frameHeight)
    title: "BioLab Studio"
    color: Theme.windowBackground
    font.pixelSize: Theme.fontSizeNormal

    // Follows the window width until the user picks a side.
    onWidthChanged: if (!sidebarChosen) sidebarCollapsed = width < 1120

    Item {
        id: stage
        anchors.fill: parent

        // Qt's read-only text claims every shortcut while it has focus, so the
        // keys arrive here as ordinary presses instead.
        Keys.onPressed: function (event) {
            if (event.modifiers !== Qt.ControlModifier)
                return
            var command = window.commands.find(function (c) { return c.key.charCodeAt(0) === event.key })
            if (command) {
                event.accepted = true
                command.run()
            }
        }

        Rectangle {
            anchors.fill: parent
            color: Theme.windowBackground
        }

        Item {
            id: pages
            anchors.left: sidebar.right
            anchors.leftMargin: Theme.shellMargin
            anchors.right: parent.right
            anchors.rightMargin: Theme.shellMargin
            height: parent.height

            readonly property var sources: ({
                "Overview": "OverviewPanel",
                "Research Projects": "ResearchProjectsPanel",
                "Sequence Explorer": "SequenceExplorerPanel",
                "Database Explorer": "DatabaseExplorerPanel",
                "Sequence Analysis": "SequenceAnalysisPanel",
                "Literature Research": "LiteratureResearchPanel",
                "Paper Reader": "PaperReaderPanel",
                "Settings": "SettingsPanel"
            })
            property string context: ""

            // Opaque, so the toolbar's blurred sample hides the sharp text under it.
            Rectangle {
                anchors.fill: parent
                color: Theme.windowBackground
            }

            Repeater {
                model: appController.sections

                // Each page is created on first visit and then kept.
                Loader {
                    id: page
                    required property string modelData
                    readonly property bool current: appController.currentSection === modelData
                    property bool visited: false

                    anchors.fill: parent
                    active: visited
                    source: "sections/" + pages.sources[modelData] + ".qml"
                    enabled: current
                    visible: current
                    opacity: 0

                    onCurrentChanged: show()
                    Component.onCompleted: show()
                    function show() {
                        if (current) {
                            visited = true
                            fade.restart()
                        } else {
                            opacity = 0
                        }
                    }
                    NumberAnimation on opacity { id: fade; running: false; from: 0; to: 1; duration: Theme.animationFast; easing.type: Theme.easingStandard }
                    Binding { target: pages; property: "context"; value: page.item ? page.item.context : ""; when: page.current }
                }
            }
        }

        // Keeps scrolled content out of the strip above the floating toolbar.
        Rectangle {
            x: pages.x
            width: pages.width
            height: Theme.shellMargin
            color: Theme.windowBackground
        }

        GlassToolbar {
            id: toolbar
            anchors.left: pages.left
            anchors.right: pages.right
            y: Theme.shellMargin
            backdrop: pages
            context: pages.context
            onSidebarToggled: {
                window.sidebarChosen = true
                window.sidebarCollapsed = !window.sidebarCollapsed
            }
        }

        GlassSidebar {
            id: sidebar
            x: Theme.shellMargin
            y: Theme.shellMargin
            height: parent.height - 2 * Theme.shellMargin
            collapsed: window.sidebarCollapsed
        }
    }

    NotificationToast {
        id: toast
        x: pages.x + (pages.width - width) / 2
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 24
        z: 10
    }

    // ------------------------------------------------------------
    // Dialogs and the requests that open them
    // ------------------------------------------------------------
    NewProjectDialog { id: newProjectDialog }
    PasteSequenceDialog { id: pasteDialog }
    RecordDialog { id: recordDialog }
    ConfirmDialog { id: confirmDialog }

    FolderDialog {
        id: projectFolderDialog
        title: "Open a BioLab Studio project folder"
        currentFolder: appController.documentsFolder()
        onAccepted: {
            if (Workspace.openProject(appController.localPath(selectedFolder)))
                appController.navigate("Research Projects")
        }
    }
    FileDialog {
        id: sequenceFileDialog
        title: "Import sequence file"
        currentFolder: appController.documentsFolder()
        nameFilters: ["Sequence files (*.fa *.fasta *.fna *.ffn *.faa *.frn *.fq *.fastq *.gb *.gbk *.gbff *.genbank *.embl *.txt *.seq *.gz)", "All files (*)"]
        onAccepted: Workspace.importFile(selectedFile)
    }
    FileDialog {
        id: documentFileDialog
        title: "Import PDF"
        currentFolder: appController.documentsFolder()
        nameFilters: ["PDF documents (*.pdf)"]
        onAccepted: {
            var problem = Workspace.ensureLibrary()
            if (!problem.length) {
                var added = projectLibrary.importDocument(appController.localPath(selectedFile))
                problem = added.error || ""
            }
            if (problem.length) {
                Workspace.notify(problem, "bad")
                return
            }
            Workspace.notify("Document added to " + appController.projectName)
            Workspace.libraryChanged()
            Workspace.showDocuments()
        }
    }

    Connections {
        target: Workspace
        function onNotified(text, tone) { toast.show(text, tone) }
        function onNewProjectRequested() { newProjectDialog.begin() }
        function onOpenProjectRequested() { projectFolderDialog.open() }
        function onImportSequenceRequested() { sequenceFileDialog.open() }
        function onPasteSequenceRequested() { pasteDialog.begin() }
        function onImportDocumentRequested() { documentFileDialog.open() }
        function onConfirmRequested(question, explanation, action, callback) { confirmDialog.ask(question, explanation, action, callback) }
        function onRecordTextRequested(record) { recordDialog.show(record) }
    }
    Component.onCompleted: Workspace.backdrop = stage

    // ------------------------------------------------------------
    // Shortcuts, inactive while a dialog is open
    // ------------------------------------------------------------
    readonly property var commands: [
        { key: "K", run: function () { toolbar.focusSearch() } },
        { key: "N", run: function () { Workspace.newProjectRequested() } },
        { key: "O", run: function () { Workspace.openProjectRequested() } },
        { key: "I", run: function () { Workspace.importSequenceRequested() } }
    ].concat(appController.sections.map(function (name, i) {
        return { key: String(i + 1), run: function () { appController.navigate(name) } }
    }))

    Instantiator {
        model: window.commands.length
        delegate: Shortcut {
            required property int index
            sequence: "Ctrl+" + window.commands[index].key
            enabled: Workspace.openDialogs === 0
            onActivated: window.commands[index].run()
        }
    }
}
