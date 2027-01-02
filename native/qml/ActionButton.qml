import QtQuick
import QtQuick.Controls.Basic

// Shared behaviour for every text button; the named variants only set colours.
Button {
    id: root

    property string iconName: ""
    property color fill: "transparent"
    property color fillHover: Theme.controlHover
    property color fillPressed: Theme.controlPressed
    property color edge: "transparent"
    property color ink: Theme.textColor
    property color iconInk: ink
    property bool busy: false

    implicitHeight: Theme.controlHeight
    implicitWidth: contentItem.implicitWidth + leftPadding + rightPadding
    leftPadding: iconName.length ? 10 : 13
    rightPadding: 13
    topPadding: 0
    bottomPadding: 0
    hoverEnabled: true
    focusPolicy: Qt.TabFocus
    font.pixelSize: Theme.fontSizeNormal
    opacity: enabled ? 1 : 0.45
    Accessible.name: text

    contentItem: Item {
        implicitWidth: row.implicitWidth
        implicitHeight: row.implicitHeight

        Row {
            id: row
            anchors.centerIn: parent
            spacing: 6

            Icon {
                anchors.verticalCenter: parent.verticalCenter
                visible: root.iconName.length > 0 && !root.busy
                name: root.iconName
                color: root.iconInk
                width: 15
                height: 15
            }
            BusySpinner {
                anchors.verticalCenter: parent.verticalCenter
                visible: root.busy
                color: root.iconInk
            }
            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: root.text
                font: root.font
                color: root.ink
            }
        }
    }

    background: Rectangle {
        radius: Theme.radiusControl
        color: root.down ? root.fillPressed : root.hovered && root.enabled ? root.fillHover : root.fill
        border.width: root.edge.a > 0 ? 1 : 0
        border.color: root.edge
        Behavior on color { ColorAnimation { duration: Theme.animationFast } }

        Rectangle {
            anchors.fill: parent
            anchors.margins: -3
            radius: parent.radius + 3
            color: "transparent"
            border.width: 2
            border.color: Theme.focusRing
            visible: root.visualFocus
        }
    }
}
