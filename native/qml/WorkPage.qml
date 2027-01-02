import QtQuick

// A page that fills the window and scrolls inside its own panels.
Item {
    id: root

    property alias title: header.title
    property alias description: header.description
    property alias actions: header.actions
    property string context: ""
    default property alias content: body.data

    SectionHeader {
        id: header
        y: Theme.pageTopInset
        width: parent.width
    }
    Item {
        id: body
        anchors.top: header.bottom
        anchors.topMargin: Theme.spacingMedium
        anchors.bottom: parent.bottom
        anchors.bottomMargin: Theme.shellMargin
        width: parent.width
    }
}
