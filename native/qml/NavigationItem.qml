import QtQuick
import QtQuick.Controls.Basic

// Sidebar row.
AbstractButton {
    id: root

    property string iconName: ""
    property bool active: false
    property bool collapsed: false

    implicitHeight: 34
    hoverEnabled: true
    focusPolicy: Qt.TabFocus
    Accessible.role: Accessible.PageTab
    Accessible.name: text

    contentItem: Item {
        Icon {
            x: 10
            anchors.verticalCenter: parent.verticalCenter
            name: root.iconName
            color: root.active ? Theme.forestColor : root.hovered ? Theme.textColor : Theme.subtleTextColor
        }
        Text {
            anchors.left: parent.left
            anchors.leftMargin: 37
            anchors.right: parent.right
            anchors.rightMargin: 6
            anchors.verticalCenter: parent.verticalCenter
            text: root.text
            font.pixelSize: Theme.fontSizeNormal
            font.weight: root.active ? 500 : 400
            color: root.active ? Theme.forestColor : Theme.textColor
            elide: Text.ElideRight
            opacity: root.collapsed ? 0 : 1
            visible: opacity > 0
            Behavior on opacity { NumberAnimation { duration: Theme.animationFast } }
        }
    }

    background: Rectangle {
        radius: 8
        color: root.active ? Theme.glassSelected : root.hovered ? Theme.glassHover : "transparent"
        border.width: root.visualFocus ? 2 : 0
        border.color: Theme.focusRing
        Behavior on color { ColorAnimation { duration: Theme.animationFast } }
    }

    HoverTip {
        x: root.width + 8
        y: (root.height - height) / 2
        text: root.text
        shown: root.collapsed && root.hovered
    }
}
