import QtQuick

// Title row at the top of a solid card, with an optional trailing slot.
Item {
    id: root

    property string title: ""
    property string detail: ""
    default property alias actions: slot.data

    implicitHeight: 28

    Text {
        id: heading
        anchors.verticalCenter: parent.verticalCenter
        text: root.title
        font.pixelSize: Theme.fontSizeBodyLarge
        font.weight: 600
        color: Theme.textColor
        Accessible.role: Accessible.Heading
    }
    Text {
        anchors.left: heading.right
        anchors.leftMargin: 10
        anchors.right: slot.left
        anchors.rightMargin: 10
        anchors.baseline: heading.baseline
        text: root.detail
        font.pixelSize: Theme.fontSizeLabel
        color: Theme.subtleTextColor
        elide: Text.ElideRight
    }
    Row {
        id: slot
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        spacing: Theme.spacingSmall
    }
}
