import QtQuick
import QtQuick.Controls.Basic

ScrollBar {
    id: root

    padding: 2
    minimumSize: 0.06
    visible: size < 1
    opacity: active || hovered ? 1 : 0.55
    Behavior on opacity { NumberAnimation { duration: Theme.animationFast } }

    contentItem: Rectangle {
        implicitWidth: 5
        implicitHeight: 5
        radius: 2.5
        color: root.pressed ? Theme.accentColor : Theme.isDark ? "#4B564C" : "#C5CEC5"
    }
}
