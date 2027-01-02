import QtQuick
import BioLabStudio
import "../js/Bio.js" as Bio

PageScroll {
    id: root

    readonly property var others: appController.recentProjects.filter(function (p) { return p.directory !== appController.projectDirectory })

    title: "Research projects"
    description: appController.sectionDescription
    contentSpacing: Theme.spacingMedium
    actions: [
        SecondaryActionButton { text: "Open project"; iconName: "folder"; onClicked: Workspace.openProjectRequested() },
        PrimaryActionButton { text: "New project"; iconName: "plus"; onClicked: Workspace.newProjectRequested() }
    ]

    InlineMessage {
        width: parent.width
        text: appController.projectError
    }

    ContentCard {
        width: parent.width
        visible: appController.isProjectOpen
        padding: 20

        Column {
            width: parent.width
            spacing: 16

            CardHeader {
                width: parent.width
                title: appController.projectName
                SecondaryActionButton { text: Workspace.showFolderLabel; onClicked: Workspace.showFolder(appController.projectDirectory) }
                SecondaryActionButton { text: "Documents and notes"; onClicked: appController.navigate("Paper Reader") }
            }
            Rectangle { width: parent.width; height: 1; color: Theme.borderColor }
            Row {
                width: parent.width
                spacing: 40

                MetadataPanel {
                    width: Math.round((parent.width - 40) * 0.6)
                    labelWidth: 100
                    entries: [
                        { label: "Organism", value: appController.projectOrganism },
                        { label: "Objective", value: appController.projectObjective },
                        { label: "Description", value: appController.projectDescription },
                        { label: "Folder", value: Workspace.displayPath(appController.projectDirectory) }
                    ]
                }
                MetadataPanel {
                    width: parent.width - 40 - Math.round((parent.width - 40) * 0.6)
                    labelWidth: 120
                    entries: [
                        { label: "Sequences", value: Bio.groupDigits(appController.projectSequenceCount) },
                        { label: "Analyses", value: Bio.groupDigits(appController.projectAnalysisCount) },
                        { label: "Source files", value: Bio.groupDigits(appController.projectSourceCount) }
                    ]
                }
            }
            Text {
                width: parent.width
                text: "Counts are read from the project database. Documents, notes and citations are kept in the same database; the first time you use them in an older project, a backup copy of the database is saved beside it."
                font.pixelSize: Theme.fontSizeLabel
                lineHeight: 1.25
                color: Theme.subtleTextColor
                wrapMode: Text.WordWrap
            }
        }
    }

    ContentCard {
        width: parent.width
        visible: !appController.isProjectOpen
        padding: 28

        EmptyState {
            width: parent.width
            iconName: "folder"
            title: "No project is open"
            text: "A project keeps documents, notes and citations for one piece of research in a folder you choose."
        }
    }

    ContentCard {
        width: parent.width
        visible: root.others.length > 0
        padding: 12

        Column {
            width: parent.width
            spacing: 4

            CardHeader { x: 8; width: parent.width - 16; title: "Recent projects" }
            Repeater {
                model: root.others
                MenuRow {
                    required property var modelData
                    width: parent.width
                    iconName: "folder"
                    text: modelData.name
                    detail: Workspace.displayPath(modelData.directory)
                    shortcutText: Bio.relativeDate(modelData.openedAt)
                    onClicked: Workspace.openProject(modelData.directory)
                }
            }
        }
    }
}
