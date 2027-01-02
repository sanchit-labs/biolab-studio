import QtQuick
import QtQuick.Controls.Basic

// One row in a dropdown, menu or search popover.
AbstractButton {
    id: root

    property string iconName: ""
    property string detail: ""
    property string shortcutText: ""
    property bool highlighted: false
    property bool ticked: false

    implicitWidth: 210
    implicitHeight: detail.length ? 42 : 30
    hoverEnabled: true
    focusPolicy: Qt.NoFocus
    opacity: enabled ? 1 : 0.45
    Accessible.name: text

    contentItem: Item {
        Icon {
            id: glyph
            x: 9
            anchors.verticalCenter: parent.verticalCenter
            width: 15
            height: 15
            visible: root.iconName.length > 0
            name: root.iconName
            color: Theme.accentColor
        }
        Column {
            anchors.left: parent.left
            anchors.leftMargin: root.iconName.length ? 33 : 9
            anchors.right: trailing.left
            anchors.rightMargin: 6
            anchors.verticalCenter: parent.verticalCenter
            spacing: 1
            Text {
                width: parent.width
                text: root.text
                font.pixelSize: Theme.fontSizeNormal
                color: Theme.textColor
                elide: Text.ElideRight
            }
            Text {
                width: parent.width
                visible: text.length > 0
                text: root.detail
                font.pixelSize: Theme.fontSizeCaption
                color: Theme.subtleTextColor
                elide: Text.ElideMiddle
            }
        }
        Row {
            id: trailing
            anchors.right: parent.right
            anchors.rightMargin: 9
            anchors.verticalCenter: parent.verticalCenter
            Text {
                visible: text.length > 0
                text: root.shortcutText
                font.pixelSize: Theme.fontSizeLabel
                color: Theme.mutedTextColor
            }
            Icon {
                visible: root.ticked
                width: 13
                height: 13
                weight: 1.6
                name: "check"
                color: Theme.accentColor
            }
        }
    }

    background: Rectangle {
        radius: Theme.radiusControl
        color: root.down ? Theme.glassPressed : root.hovered || root.highlighted ? Theme.glassHover : "transparent"
    }
}
