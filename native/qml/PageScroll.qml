import QtQuick
import QtQuick.Controls.Basic

// A page that scrolls as a whole, passing under the glass toolbar.
Item {
    id: root

    property alias lead: header.lead
    property alias title: header.title
    property string shortTitle: title
    property alias description: header.description
    property alias actions: header.actions
    property int maximumWidth: 1200
    property int contentSpacing: Theme.spacingLarge
    default property alias content: column.data
    // The toolbar names the page once its own title has scrolled away.
    readonly property string context: flick.contentY > Theme.fontSizeTitle + 20 ? shortTitle : ""

    Flickable {
        id: flick
        anchors.fill: parent
        contentHeight: column.y + column.height + Theme.spacingLarge
        boundsBehavior: Flickable.StopAtBounds
        ScrollBar.vertical: AppScrollBar {
            topPadding: Theme.pageTopInset - 8
            bottomPadding: 8
            x: flick.width + 2
        }

        SectionHeader {
            id: header
            x: column.x
            y: Theme.pageTopInset
            width: column.width
        }
        Column {
            id: column
            x: Math.round((flick.width - width) / 2)
            y: header.y + header.height + Theme.spacingMedium
            width: Math.min(flick.width, root.maximumWidth)
            spacing: root.contentSpacing
        }
    }
}
