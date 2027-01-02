import QtQuick

// Page title, one line of description, and the page's own actions.
Item {
    id: root

    property string lead: ""
    property string title: ""
    property string description: ""
    default property alias actions: slot.data

    implicitHeight: words.implicitHeight

    Column {
        id: words
        anchors.left: parent.left
        anchors.leftMargin: 2
        anchors.right: slot.left
        anchors.rightMargin: Theme.spacingMedium
        spacing: 3

        Text {
            visible: text.length > 0
            text: root.lead
            font.pixelSize: Theme.fontSizeBodyLarge
            color: Theme.accentColor
        }
        Text {
            width: parent.width
            text: root.title
            font.pixelSize: Theme.fontSizeTitle
            font.weight: 600
            font.letterSpacing: -0.3
            color: Theme.textColor
            elide: Text.ElideRight
            Accessible.role: Accessible.Heading
        }
        Text {
            width: parent.width
            visible: text.length > 0
            text: root.description
            font.pixelSize: Theme.fontSizeNormal
            color: Theme.subtleTextColor
            wrapMode: Text.WordWrap
        }
    }
    Row {
        id: slot
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        spacing: Theme.spacingSmall
    }
}
