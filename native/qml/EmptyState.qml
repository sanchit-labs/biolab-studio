import QtQuick

// Honest empty space: what belongs here and how to get it.
Item {
    id: root

    property string iconName: ""
    property string title: ""
    property string text: ""
    property bool busy: false
    default property alias actions: row.data

    implicitHeight: column.implicitHeight
    implicitWidth: 420

    Column {
        id: column
        anchors.centerIn: parent
        width: Math.min(parent.width - 32, 420)
        spacing: 6

        Item {
            anchors.horizontalCenter: parent.horizontalCenter
            width: 24
            height: 30
            visible: root.iconName.length > 0 || root.busy
            Icon {
                visible: !root.busy
                width: 24
                height: 24
                name: root.iconName
                color: Theme.accentColor
            }
            BusySpinner {
                visible: root.busy
                x: 3
                y: 3
                width: 18
                height: 18
            }
        }
        Text {
            width: parent.width
            horizontalAlignment: Text.AlignHCenter
            visible: text.length > 0
            text: root.title
            font.pixelSize: Theme.fontSizeBodyLarge
            font.weight: 500
            color: Theme.textColor
            wrapMode: Text.WordWrap
        }
        Text {
            width: parent.width
            horizontalAlignment: Text.AlignHCenter
            visible: text.length > 0
            text: root.text
            font.pixelSize: Theme.fontSizeNormal
            lineHeight: 1.25
            color: Theme.subtleTextColor
            wrapMode: Text.WordWrap
        }
        Item {
            width: 1
            height: 6
            visible: row.children.length > 0
        }
        Row {
            id: row
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: Theme.spacingSmall
        }
    }
}
