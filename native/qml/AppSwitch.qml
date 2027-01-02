import QtQuick
import QtQuick.Controls.Basic

Switch {
    id: root

    implicitWidth: 36
    implicitHeight: 22
    padding: 0
    Accessible.name: text

    contentItem: Item {}
    indicator: Rectangle {
        width: 36
        height: 22
        radius: 11
        color: root.checked ? Theme.accentColor : Theme.isDark ? "#3A443B" : "#DCE3DB"
        Behavior on color { ColorAnimation { duration: Theme.animationFast } }

        Rectangle {
            x: root.checked ? 16 : 2
            y: 2
            width: 18
            height: 18
            radius: 9
            color: "#FFFFFF"
            Behavior on x { NumberAnimation { duration: Theme.animationFast; easing.type: Theme.easingStandard } }
        }
        Rectangle {
            anchors.fill: parent
            anchors.margins: -3
            radius: 14
            color: "transparent"
            border.width: 2
            border.color: Theme.focusRing
            visible: root.visualFocus
        }
    }
}
