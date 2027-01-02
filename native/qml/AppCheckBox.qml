import QtQuick
import QtQuick.Controls.Basic

CheckBox {
    id: root

    implicitHeight: Theme.controlHeight
    padding: 0
    spacing: 7
    font.pixelSize: Theme.fontSizeNormal
    opacity: enabled ? 1 : 0.5

    indicator: Rectangle {
        y: (root.height - height) / 2
        width: 16
        height: 16
        radius: 4.5
        color: root.checked ? Theme.accentColor : Theme.surfaceColor
        border.width: root.visualFocus ? 2 : 1
        border.color: root.visualFocus ? Theme.focusRing : root.checked ? Theme.accentColor : Theme.controlBorder
        Icon {
            anchors.centerIn: parent
            width: 12
            height: 12
            weight: 1.7
            visible: root.checked
            name: "check"
            color: Theme.isDark ? "#141814" : "#FFFFFF"
        }
    }
    contentItem: Text {
        leftPadding: 16 + root.spacing
        text: root.text
        font: root.font
        color: Theme.textColor
        verticalAlignment: Text.AlignVCenter
    }
}
