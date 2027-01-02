import QtQuick
import BioLabStudio
import "../js/Bio.js" as Bio

PageScroll {
    id: root

    readonly property var lastProject: appController.recentProjects[0] || null

    // Opened projects and recorded work, newest first. Nothing here is inferred.
    readonly property var activity: {
        var icons = { "sequence": "sequence", "analysis": "analysis", "paper": "paper" }
        var projects = appController.recentProjects.map(function (p) {
            return { text: p.name, detail: "Opened project", at: p.openedAt, icon: "folder", directory: p.directory }
        })
        var work = appController.recentActivity.map(function (a) {
            return { text: a.title, detail: a.detail, at: a.at, icon: icons[a.kind] || "clock", section: a.section }
        })
        return projects.concat(work).sort(function (a, b) { return new Date(b.at) - new Date(a.at) }).slice(0, 7)
    }

    function greeting() {
        var hour = new Date().getHours()
        return hour < 5 || hour >= 18 ? "Good evening" : hour < 12 ? "Good morning" : "Good afternoon"
    }

    lead: greeting()
    title: "Welcome to BioLab Studio"
    shortTitle: "Overview"
    description: appController.sectionDescription
    contentSpacing: Theme.spacingMedium

    component Figure: Column {
        property int value: 0
        property string label: ""
        visible: value > 0
        spacing: 1
        Text {
            text: Bio.groupDigits(parent.value)
            font.pixelSize: Theme.fontSizeSection
            font.weight: 600
            color: Theme.textColor
        }
        Text {
            text: parent.label
            font.pixelSize: Theme.fontSizeLabel
            color: Theme.subtleTextColor
        }
    }

    // ------------------------------------------------------------
    // Research workspace
    // ------------------------------------------------------------
    ContentCard {
        width: parent.width
        padding: 20

        Column {
            width: parent.width
            spacing: 18

            Item {
                width: parent.width
                height: Math.max(words.height, buttons.height)

                Column {
                    id: words
                    anchors.left: parent.left
                    anchors.right: buttons.left
                    anchors.rightMargin: Theme.spacingLarge
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 3

                    Text {
                        visible: appController.isProjectOpen
                        text: "Current project"
                        font.pixelSize: Theme.fontSizeLabel
                        color: Theme.accentColor
                    }
                    Text {
                        width: parent.width
                        text: appController.isProjectOpen ? appController.projectName : "Your research workspace is ready."
                        textFormat: Text.PlainText
                        font.pixelSize: Theme.fontSizeSection
                        font.weight: 600
                        color: Theme.textColor
                        elide: Text.ElideRight
                    }
                    Text {
                        width: parent.width
                        text: !appController.isProjectOpen ? "Create a project or open an existing one to begin analysing biological data."
                            : [appController.projectOrganism, Workspace.displayPath(appController.projectDirectory)].filter(function (s) { return s.length }).join("  ·  ")
                        textFormat: Text.PlainText
                        font.pixelSize: Theme.fontSizeNormal
                        color: Theme.subtleTextColor
                        elide: Text.ElideMiddle
                    }
                }
                Row {
                    id: buttons
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: Theme.spacingSmall

                    SecondaryActionButton {
                        visible: !appController.isProjectOpen
                        text: "Open project"
                        onClicked: Workspace.openProjectRequested()
                    }
                    PrimaryActionButton {
                        visible: !appController.isProjectOpen
                        text: "Create project"
                        onClicked: Workspace.newProjectRequested()
                    }
                    SecondaryActionButton {
                        visible: appController.isProjectOpen
                        text: Workspace.showFolderLabel
                        onClicked: Workspace.showFolder(appController.projectDirectory)
                    }
                    PrimaryActionButton {
                        visible: appController.isProjectOpen
                        text: "Project details"
                        onClicked: appController.navigate("Research Projects")
                    }
                }
            }

            Rectangle {
                width: parent.width
                height: 1
                color: Theme.borderColor
                visible: figures.visible || nothingYet.visible || reopen.visible
            }
            Row {
                id: figures
                readonly property int inProject: appController.projectSequenceCount + appController.projectAnalysisCount + appController.projectSourceCount
                visible: appController.isProjectOpen && inProject > 0 || Workspace.sequences.length > 0
                spacing: 48
                Figure { value: appController.projectSequenceCount; label: "Sequences in project" }
                Figure { value: appController.projectAnalysisCount; label: "Analyses in project" }
                Figure { value: appController.projectSourceCount; label: "Source files" }
                Figure { value: Workspace.sequences.length; label: "Sequences loaded this session" }
            }
            Text {
                id: nothingYet
                visible: appController.isProjectOpen && !figures.visible
                text: "No sequences or analyses are saved in this project yet."
                font.pixelSize: Theme.fontSizeNormal
                color: Theme.subtleTextColor
            }
            Item {
                id: reopen
                visible: !appController.isProjectOpen && root.lastProject !== null
                width: parent.width
                height: 30

                Icon {
                    id: folder
                    anchors.verticalCenter: parent.verticalCenter
                    name: "folder"
                    color: Theme.accentColor
                }
                Text {
                    anchors.left: folder.right
                    anchors.leftMargin: 10
                    anchors.right: reopenButton.left
                    anchors.rightMargin: 12
                    anchors.verticalCenter: parent.verticalCenter
                    text: root.lastProject ? root.lastProject.name + "  ·  opened " + Bio.relativeDate(root.lastProject.openedAt).replace(/^[TYJ]/, function (c) { return c.toLowerCase() }) : ""
                    textFormat: Text.PlainText
                    font.pixelSize: Theme.fontSizeNormal
                    color: Theme.textColor
                    elide: Text.ElideRight
                }
                ActionButton {
                    id: reopenButton
                    anchors.right: parent.right
                    text: "Open recent project"
                    ink: Theme.forestColor
                    onClicked: Workspace.openProject(root.lastProject.directory)
                }
            }
        }
    }

    // ------------------------------------------------------------
    // Recent activity and quick actions
    // ------------------------------------------------------------
    Item {
        width: parent.width
        height: Math.max(recent.implicitHeight, actions.implicitHeight)

        ContentCard {
            id: recent
            anchors.left: parent.left
            anchors.right: actions.left
            anchors.rightMargin: Theme.spacingMedium
            height: parent.height
            padding: 12

            Column {
                width: parent.width
                spacing: 4

                CardHeader { x: 8; width: parent.width - 16; title: "Recent activity" }

                Repeater {
                    model: root.activity
                    MenuRow {
                        required property var modelData
                        width: parent.width
                        text: modelData.text
                        detail: modelData.detail
                        iconName: modelData.icon
                        shortcutText: Bio.relativeDate(modelData.at)
                        onClicked: {
                            if (modelData.section)
                                appController.navigate(modelData.section)
                            else if (Workspace.openProject(modelData.directory))
                                appController.navigate("Research Projects")
                        }
                    }
                }
                Text {
                    x: 8
                    width: parent.width - 16
                    visible: root.activity.length === 0
                    text: "Projects you open, sequences you import, analyses you run and papers you read are listed here."
                    font.pixelSize: Theme.fontSizeNormal
                    lineHeight: 1.25
                    color: Theme.subtleTextColor
                    wrapMode: Text.WordWrap
                }
            }
        }

        ContentCard {
            id: actions
            anchors.right: parent.right
            width: Math.round(parent.width * 0.38)
            height: parent.height
            padding: 12

            Column {
                width: parent.width
                spacing: 4

                CardHeader { x: 8; width: parent.width - 16; title: "Quick actions" }

                MenuRow {
                    width: parent.width
                    iconName: "folder"
                    text: "New research project"
                    detail: "Create a folder for related work"
                    shortcutText: Workspace.shortcutHint("N")
                    onClicked: Workspace.newProjectRequested()
                }
                MenuRow {
                    width: parent.width
                    iconName: "import"
                    text: "Import sequence"
                    detail: "FASTA, FASTQ, GenBank or EMBL file"
                    shortcutText: Workspace.shortcutHint("I")
                    onClicked: Workspace.importSequenceRequested()
                }
                MenuRow {
                    width: parent.width
                    iconName: "database"
                    text: "Explore databases"
                    detail: "NCBI, UniProt, ENA and DDBJ"
                    onClicked: appController.navigate("Database Explorer")
                }
                MenuRow {
                    width: parent.width
                    iconName: "literature"
                    text: "Search literature"
                    detail: "PubMed and Europe PMC"
                    onClicked: appController.navigate("Literature Research")
                }
            }
        }
    }
}
