import QtQuick

// A label above one control.
Column {
    id: root

    property string label: ""
    default property alias content: slot.data

    spacing: 5

    Text {
        text: root.label
        font.pixelSize: Theme.fontSizeLabel
        color: Theme.subtleTextColor
    }
    Item {
        id: slot
        width: root.width
        height: childrenRect.height
    }
}
