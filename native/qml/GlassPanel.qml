import QtQuick

// A glass surface with a padded content slot, for the sidebar and toolbar.
GlassSurface {
    id: root

    property int padding: 10
    default property alias content: slot.data

    Item {
        id: slot
        anchors.fill: parent
        anchors.margins: root.padding
    }
}
