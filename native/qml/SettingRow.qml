import QtQuick

// One setting: what it is on the left, its control on the right.
Item {
    id: root

    property string title: ""
    property string detail: ""
    property bool last: false
    default property alias control: slot.data

    width: parent ? parent.width : 0
    implicitHeight: words.implicitHeight + 24

    Column {
        id: words
        anchors.left: parent.left
        anchors.right: slot.left
        anchors.rightMargin: Theme.spacingLarge
        anchors.verticalCenter: parent.verticalCenter
        spacing: 2
        Text {
            width: parent.width
            text: root.title
            font.pixelSize: Theme.fontSizeNormal
            color: Theme.textColor
            wrapMode: Text.WordWrap
        }
        Text {
            width: parent.width
            visible: text.length > 0
            text: root.detail
            font.pixelSize: Theme.fontSizeLabel
            color: Theme.subtleTextColor
            wrapMode: Text.WordWrap
        }
    }
    Row {
        id: slot
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        spacing: Theme.spacingSmall
    }
    Rectangle {
        anchors.bottom: parent.bottom
        width: parent.width
        height: 1
        color: Theme.borderColor
        visible: !root.last
    }
}
