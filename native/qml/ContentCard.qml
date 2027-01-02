import QtQuick

// Solid surface for scientific content. The padded column sizes the card when
// it holds ordinary content; set `padding: 0` and anchor children for tables.
Rectangle {
    id: root

    property int padding: Theme.spacingMedium
    default property alias content: slot.data

    implicitHeight: slot.childrenRect.height + 2 * padding
    radius: Theme.radiusCard
    color: Theme.surfaceColor
    border.width: 1
    border.color: Theme.borderColor

    Item {
        id: slot
        anchors.fill: parent
        anchors.margins: root.padding
    }
}
