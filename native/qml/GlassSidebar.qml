import QtQuick

GlassPanel {
    id: root

    property bool collapsed: false

    readonly property var items: [
        { section: "Overview", icon: "overview" },
        { section: "Research Projects", icon: "folder" },
        { section: "Sequence Explorer", icon: "sequence" },
        { section: "Database Explorer", icon: "database" },
        { section: "Sequence Analysis", icon: "analysis" },
        { section: "Literature Research", icon: "literature" },
        { section: "Paper Reader", icon: "paper" }
    ]

    width: collapsed ? 57 : 208
    padding: 10
    Behavior on width { NumberAnimation { duration: Theme.animationMedium; easing.type: Theme.easingStandard } }

    Item {
        id: brand
        width: parent.width
        height: 36
        clip: true

        Image {
            x: root.collapsed ? 4 : 6
            anchors.verticalCenter: parent.verticalCenter
            width: 28
            height: 28
            source: "../resources/brand-mark.png"
            sourceSize: Qt.size(96, 96)
            mipmap: true
        }
        Text {
            x: 43
            anchors.verticalCenter: parent.verticalCenter
            text: "BioLab Studio"
            font.pixelSize: 14
            font.weight: 600
            color: Theme.textColor
            opacity: root.collapsed ? 0 : 1
            Behavior on opacity { NumberAnimation { duration: Theme.animationFast } }
        }
    }

    Column {
        id: nav
        anchors.top: brand.bottom
        anchors.topMargin: 14
        width: parent.width
        spacing: 2

        Repeater {
            id: entries
            model: root.items
            NavigationItem {
                required property var modelData
                width: nav.width
                text: Workspace.sectionLabel(modelData.section)
                iconName: modelData.icon
                active: appController.currentSection === modelData.section
                collapsed: root.collapsed
                onClicked: appController.navigate(modelData.section)
            }
        }
    }

    NavigationItem {
        id: settings
        anchors.bottom: parent.bottom
        width: parent.width
        text: "Settings"
        iconName: "settings"
        active: appController.currentSection === text
        collapsed: root.collapsed
        onClicked: appController.navigate(text)
    }
}
