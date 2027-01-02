import QtQuick
import QtQuick.Controls.Basic

// Icon-only button. `label` is both the tooltip and the accessible name.
AbstractButton {
    id: root

    property string iconName: ""
    property string label: ""
    property color ink: Theme.subtleTextColor
    property int iconSize: 16
    property bool menuOpen: false    // keeps the tooltip off an open menu

    implicitWidth: 28
    implicitHeight: 28
    hoverEnabled: true
    focusPolicy: Qt.TabFocus
    opacity: enabled ? 1 : 0.4
    Accessible.name: label

    contentItem: Item {
        Icon {
            anchors.centerIn: parent
            width: root.iconSize
            height: root.iconSize
            name: root.iconName
            color: root.hovered ? Theme.textColor : root.ink
        }
    }

    background: Rectangle {
        radius: Theme.radiusControl
        color: root.down || root.menuOpen ? Theme.glassPressed : root.hovered ? Theme.glassHover : "transparent"
        border.width: root.visualFocus ? 2 : 0
        border.color: Theme.focusRing
        Behavior on color { ColorAnimation { duration: Theme.animationFast } }
    }

    HoverTip { text: root.label; shown: root.hovered && !root.down && !root.menuOpen }
}
