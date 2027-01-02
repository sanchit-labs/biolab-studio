import QtQuick
import QtQuick.Controls.Basic

// Slim toolbar: sidebar toggle, active project, page context, search,
// connection state and the add menu.
GlassPanel {
    id: root

    property string context: ""
    signal sidebarToggled()

    function focusSearch() {
        search.forceActiveFocus()
        search.selectAll()
    }

    height: Theme.toolbarHeight
    padding: 8

    Row {
        id: leading
        height: parent.height
        spacing: 4

        IconButton {
            iconName: "sidebar"
            label: "Show or hide sidebar labels"
            onClicked: root.sidebarToggled()
        }

        AbstractButton {
            id: project
            height: 28
            width: Math.min(projectLabel.implicitWidth + 50, 210)
            hoverEnabled: true
            focusPolicy: Qt.TabFocus
            text: appController.isProjectOpen ? appController.projectName : "No project"
            Accessible.name: "Active project: " + text
            onClicked: projectMenu.visible ? projectMenu.close() : projectMenu.open()

            contentItem: Item {
                Icon {
                    x: 7
                    anchors.verticalCenter: parent.verticalCenter
                    width: 15
                    height: 15
                    name: "folder"
                    color: appController.isProjectOpen ? Theme.accentColor : Theme.mutedTextColor
                }
                Text {
                    id: projectLabel
                    x: 28
                    width: parent.width - 48
                    anchors.verticalCenter: parent.verticalCenter
                    text: project.text
                    font.pixelSize: Theme.fontSizeNormal
                    color: appController.isProjectOpen ? Theme.textColor : Theme.subtleTextColor
                    elide: Text.ElideRight
                }
                Icon {
                    anchors.right: parent.right
                    anchors.rightMargin: 6
                    anchors.verticalCenter: parent.verticalCenter
                    width: 11
                    height: 11
                    name: "chevron-down"
                    color: Theme.mutedTextColor
                }
            }
            background: Rectangle {
                radius: Theme.radiusControl
                color: project.down || projectMenu.visible ? Theme.glassPressed : project.hovered ? Theme.glassHover : "transparent"
                border.width: project.visualFocus ? 2 : 0
                border.color: Theme.focusRing
            }

            GlassMenu {
                id: projectMenu
                y: project.height + 12
                width: 300

                Repeater {
                    model: appController.recentProjects
                    MenuRow {
                        required property var modelData
                        width: parent.width
                        text: modelData.name
                        detail: Workspace.displayPath(modelData.directory)
                        iconName: "folder"
                        ticked: appController.isProjectOpen && appController.projectDirectory === modelData.directory
                        onClicked: {
                            projectMenu.close()
                            if (!ticked)
                                Workspace.openProject(modelData.directory)
                        }
                    }
                }
                Rectangle {
                    x: 9
                    width: parent.width - 18
                    height: 1
                    color: Theme.glassBorderColor
                    visible: appController.recentProjects.length > 0
                }
                MenuRow {
                    width: parent.width
                    text: "Open project…"
                    iconName: "external"
                    shortcutText: Workspace.shortcutHint("O")
                    onClicked: { projectMenu.close(); Workspace.openProjectRequested() }
                }
                MenuRow {
                    width: parent.width
                    text: "New project…"
                    iconName: "plus"
                    shortcutText: Workspace.shortcutHint("N")
                    onClicked: { projectMenu.close(); Workspace.newProjectRequested() }
                }
            }
        }
    }

    Text {
        id: contextLabel
        anchors.left: leading.right
        anchors.leftMargin: 10
        anchors.right: search.left
        anchors.rightMargin: 12
        anchors.verticalCenter: parent.verticalCenter
        text: root.context
        font.pixelSize: Theme.fontSizeLabel
        color: Theme.subtleTextColor
        elide: Text.ElideRight
        opacity: text.length ? 1 : 0
        visible: width > 60
        Behavior on opacity { NumberAnimation { duration: Theme.animationFast } }
    }

    GlobalSearch {
        id: search
        readonly property real centred: (parent.width - width) / 2
        x: Math.max(Math.min(centred, trailing.x - width - 12), leading.width + 12)
        anchors.verticalCenter: parent.verticalCenter
        width: Math.max(160, Math.min(320, root.width * 0.3))
    }

    Row {
        id: trailing
        anchors.right: parent.right
        height: parent.height
        spacing: 2

        AbstractButton {
            id: network
            readonly property int state_: networkStatusMonitor.status
            height: 28
            width: networkLabel.implicitWidth + 29
            hoverEnabled: true
            focusPolicy: Qt.TabFocus
            text: ["Checking…", "Online", "Offline", "NCBI unavailable"][state_]
            Accessible.name: networkStatusMonitor.statusText
            onClicked: networkStatusMonitor.checkNow()

            contentItem: Item {
                StatusIndicator {
                    x: 9
                    anchors.verticalCenter: parent.verticalCenter
                    tone: ["neutral", "good", "bad", "warning"][network.state_]
                }
                Text {
                    id: networkLabel
                    x: 21
                    anchors.verticalCenter: parent.verticalCenter
                    text: network.text
                    font.pixelSize: Theme.fontSizeLabel
                    color: Theme.subtleTextColor
                }
            }
            background: Rectangle {
                radius: Theme.radiusControl
                color: network.hovered ? Theme.glassHover : "transparent"
                border.width: network.visualFocus ? 2 : 0
                border.color: Theme.focusRing
            }
            HoverTip { text: networkStatusMonitor.statusText + " — click to check again"; shown: network.hovered }
        }

        IconButton {
            id: add
            iconName: "plus"
            label: "New or import"
            menuOpen: addMenu.visible
            onClicked: addMenu.visible ? addMenu.close() : addMenu.open()

            GlassMenu {
                id: addMenu
                x: add.width - width
                y: add.height + 12
                width: 240

                MenuRow {
                    width: parent.width
                    text: "New project…"
                    iconName: "folder"
                    shortcutText: Workspace.shortcutHint("N")
                    onClicked: { addMenu.close(); Workspace.newProjectRequested() }
                }
                MenuRow {
                    width: parent.width
                    text: "Import sequence file…"
                    iconName: "import"
                    shortcutText: Workspace.shortcutHint("I")
                    onClicked: { addMenu.close(); Workspace.importSequenceRequested() }
                }
                MenuRow {
                    width: parent.width
                    text: "Paste sequence…"
                    iconName: "clipboard"
                    onClicked: { addMenu.close(); Workspace.pasteSequenceRequested() }
                }
                MenuRow {
                    width: parent.width
                    enabled: appController.isProjectOpen
                    text: appController.isProjectOpen ? "Import PDF to project…" : "Import PDF (needs a project)"
                    iconName: "paper"
                    onClicked: { addMenu.close(); Workspace.importDocumentRequested() }
                }
            }
        }
    }
}
