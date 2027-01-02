import QtQuick
import QtQuick.Controls.Basic

// Small label that appears after a pause over an icon-only control.
ToolTip {
    id: root

    property bool shown: false

    visible: shown && text.length > 0
    delay: 600
    padding: 0
    leftPadding: 8
    rightPadding: 8
    topPadding: 4
    bottomPadding: 5
    font.pixelSize: Theme.fontSizeCaption

    contentItem: Text {
        text: root.text
        font: root.font
        color: Theme.textColor
    }
    background: Rectangle {
        radius: 6
        color: Theme.surfaceColor
        border.width: 1
        border.color: Theme.controlBorder
    }
    enter: Transition { NumberAnimation { property: "opacity"; from: 0; to: 1; duration: Theme.animationFast } }
    exit: Transition { NumberAnimation { property: "opacity"; from: 1; to: 0; duration: Theme.animationFast } }
}
