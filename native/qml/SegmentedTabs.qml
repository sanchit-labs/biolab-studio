import QtQuick
import QtQuick.Controls.Basic

// Switches between views of the same material.
Item {
    id: root

    property var tabs: []
    property int currentIndex: 0
    signal picked(int index)

    implicitWidth: row.implicitWidth + 4
    implicitHeight: Theme.controlHeight

    Rectangle {
        anchors.fill: parent
        radius: Theme.radiusControl + 1
        color: Theme.isDark ? "#232923" : "#EBEFEA"
    }
    Rectangle {
        readonly property Item tab: repeater.count > 0 ? repeater.itemAt(root.currentIndex) : null
        x: 2 + (tab ? tab.x : 0)
        y: 2
        width: tab ? tab.width : 0
        height: parent.height - 4
        radius: Theme.radiusControl - 1
        color: Theme.isDark ? "#37423A" : "#FFFFFF"
        border.width: 1
        border.color: Theme.isDark ? "#414D43" : "#DFE5DE"
        Behavior on x { NumberAnimation { duration: Theme.animationMedium; easing.type: Theme.easingStandard } }
        Behavior on width { NumberAnimation { duration: Theme.animationMedium; easing.type: Theme.easingStandard } }
    }
    Row {
        id: row
        x: 2
        height: parent.height

        Repeater {
            id: repeater
            model: root.tabs

            AbstractButton {
                id: tab
                required property int index
                required property string modelData

                text: modelData
                width: label.implicitWidth + 24
                height: root.height
                hoverEnabled: true
                focusPolicy: Qt.TabFocus
                Accessible.role: Accessible.PageTab
                Accessible.name: text
                onClicked: {
                    root.currentIndex = index
                    root.picked(index)
                }
                contentItem: Item {
                    Text {
                        id: label
                        anchors.centerIn: parent
                        text: tab.text
                        font.pixelSize: Theme.fontSizeNormal
                        color: tab.index === root.currentIndex ? Theme.forestColor : tab.hovered ? Theme.textColor : Theme.subtleTextColor
                    }
                }
                background: Rectangle {
                    color: "transparent"
                    radius: Theme.radiusControl
                    border.width: tab.visualFocus ? 2 : 0
                    border.color: Theme.focusRing
                }
            }
        }
    }
}
