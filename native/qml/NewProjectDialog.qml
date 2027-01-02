import QtQuick
import QtQuick.Dialogs

ModalDialog {
    id: root

    property string parentFolder: ""

    title: "New research project"
    description: "Creates a folder with a project file and an empty database."
    dialogWidth: 500

    function begin() {
        name.clear()
        organism.clear()
        objective.clear()
        notes.text = ""
        problem.text = ""
        if (!parentFolder.length)
            parentFolder = appController.localPath(appController.documentsFolder())
        open()
        name.forceActiveFocus()
    }

    function create() {
        var error = appController.createProject(parentFolder, name.text.trim(), organism.text.trim(), notes.text.trim(), objective.text.trim())
        if (error.length) {
            problem.text = error
            return
        }
        close()
        Workspace.notify("Created " + appController.projectName)
        appController.navigate("Research Projects")
    }

    Column {
        width: parent.width
        spacing: 14

        FormField {
            width: parent.width
            label: "Name"
            AppTextField {
                id: name
                width: parent.width
                placeholderText: "Project name"
                maximumLength: 120
                onAccepted: if (createButton.enabled) root.create()
            }
        }
        Row {
            width: parent.width
            spacing: 12
            FormField {
                width: (parent.width - 12) / 2
                label: "Organism (optional)"
                AppTextField { id: organism; width: parent.width; placeholderText: "e.g. Homo sapiens" }
            }
            FormField {
                width: (parent.width - 12) / 2
                label: "Objective (optional)"
                AppTextField { id: objective; width: parent.width; placeholderText: "What the project sets out to do" }
            }
        }
        FormField {
            width: parent.width
            label: "Description (optional)"
            CodeArea { id: notes; width: parent.width; height: 72; mono: false }
        }
        FormField {
            width: parent.width
            label: "Location"
            Item {
                width: parent.width
                height: Theme.controlHeight
                Text {
                    anchors.left: parent.left
                    anchors.right: choose.left
                    anchors.rightMargin: 10
                    anchors.verticalCenter: parent.verticalCenter
                    text: Workspace.displayPath(root.parentFolder)
                    font.pixelSize: Theme.fontSizeNormal
                    color: Theme.textColor
                    elide: Text.ElideMiddle
                }
                SecondaryActionButton {
                    id: choose
                    anchors.right: parent.right
                    text: "Choose…"
                    onClicked: folderDialog.open()
                }
            }
        }
        InlineMessage { id: problem; width: parent.width }
    }

    FolderDialog {
        id: folderDialog
        title: "Choose where to create the project"
        currentFolder: appController.documentsFolder()
        onAccepted: root.parentFolder = appController.localPath(selectedFolder)
    }

    footer: [
        SecondaryActionButton { text: "Cancel"; onClicked: root.close() },
        PrimaryActionButton {
            id: createButton
            text: "Create project"
            enabled: name.text.trim().length > 0 && root.parentFolder.length > 0
            onClicked: root.create()
        }
    ]
}
