import QtQuick
import BioLabStudio

PageScroll {
    id: root

    title: "Settings"
    description: appController.sectionDescription
    maximumWidth: 720
    contentSpacing: 20

    component Group: Column {
        property string title: ""
        default property alias rows: list.data
        width: parent.width
        spacing: 8
        Text {
            x: 2
            text: parent.title
            font.pixelSize: Theme.fontSizeBodyLarge
            font.weight: 600
            color: Theme.textColor
        }
        ContentCard {
            width: parent.width
            padding: 0
            implicitHeight: list.height + 8
            Column {
                id: list
                x: 16
                y: 4
                width: parent.width - 32
            }
        }
    }

    Group {
        title: "Appearance"
        SettingRow {
            title: "Theme"
            SegmentedTabs {
                tabs: ["Light", "Dark"]
                currentIndex: themeController.isDark ? 1 : 0
                onPicked: function (index) {
                    themeController.isDark = index === 1
                    currentIndex = Qt.binding(function () { return themeController.isDark ? 1 : 0 })
                }
            }
        }
        SettingRow {
            title: "Reduce motion"
            detail: "Turns off transitions and movement in the interface."
            last: true
            AppSwitch {
                text: "Reduce motion"
                checked: themeController.reduceMotion
                onToggled: themeController.reduceMotion = checked
            }
        }
    }

    Group {
        title: "Connection"
        SettingRow {
            title: "Research databases"
            detail: networkStatusMonitor.statusText
            last: true
            StatusIndicator {
                anchors.verticalCenter: parent.verticalCenter
                tone: ["neutral", "good", "bad", "warning"][networkStatusMonitor.status]
            }
            SecondaryActionButton {
                text: "Check now"
                busy: networkStatusMonitor.status === 0
                onClicked: networkStatusMonitor.checkNow()
            }
        }
    }

    Group {
        title: "History"
        SettingRow {
            title: "Recent projects"
            detail: "Clears the list only. Project folders are not changed."
            SecondaryActionButton {
                text: "Clear list"
                enabled: appController.recentProjects.length > 0
                onClicked: Workspace.confirmRequested("Clear recent projects?", "The list is emptied. Your project folders are not changed.", "Clear list", function () { appController.clearRecentProjects() })
            }
        }
        SettingRow {
            title: "Recent activity"
            detail: "Imports, analyses and papers listed on the Overview page."
            last: true
            SecondaryActionButton {
                text: "Clear history"
                enabled: appController.recentActivity.length > 0
                onClicked: Workspace.confirmRequested("Clear recent activity?", "The list on the Overview page is emptied.", "Clear history", function () { appController.clearRecentActivity() })
            }
        }
    }

    Group {
        title: "About"
        Item {
            width: parent.width
            height: 72

            Image {
                id: mark
                anchors.verticalCenter: parent.verticalCenter
                width: 40
                height: 40
                sourceSize: Qt.size(160, 160)
                source: "../../resources/brand-mark.png"
                fillMode: Image.PreserveAspectFit
                mipmap: true
            }
            Column {
                anchors.left: mark.right
                anchors.leftMargin: 14
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                spacing: 2
                Text {
                    text: "BioLab Studio " + Qt.application.version
                    font.pixelSize: Theme.fontSizeNormal
                    font.weight: 500
                    color: Theme.textColor
                }
                Text {
                    width: parent.width
                    text: "Sequence, database and literature tools for biological research."
                    font.pixelSize: Theme.fontSizeLabel
                    color: Theme.subtleTextColor
                    wrapMode: Text.WordWrap
                }
            }
        }
    }
}
