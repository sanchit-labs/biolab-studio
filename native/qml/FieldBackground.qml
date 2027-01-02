import QtQuick

// Shared frame for every editable control.
Rectangle {
    property bool active: false
    property bool hovered: false

    radius: Theme.radiusControl
    color: Theme.surfaceColor
    border.width: active ? 1.5 : 1
    border.color: active ? Theme.accentColor : hovered ? Theme.pastelGreen : Theme.controlBorder
    Behavior on border.color { ColorAnimation { duration: Theme.animationFast } }
}
