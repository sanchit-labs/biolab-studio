import QtQuick
import QtQuick.Controls.Basic

// Contextual details beside a list. Solid, because it holds record data; it
// slides in from nothing and gives its width back when closed.
Item {
    id: root

    property bool open: false
    property string title: ""
    property string subtitle: ""
    property int contentSpacing: Theme.spacingMedium
    default property alias content: column.data
    property alias footer: footerRow.data
    signal closed()

    width: open ? Theme.inspectorWidth + Theme.shellMargin : 0
    clip: true
    visible: width > 0
    Behavior on width { NumberAnimation { duration: Theme.animationMedium; easing.type: Theme.easingStandard } }

    function scrollToTop() { flick.contentY = 0 }

    Rectangle {
        id: panel
        x: Theme.shellMargin
        width: Theme.inspectorWidth
        height: parent.height
        radius: Theme.radiusCard
        color: Theme.surfaceColor
        border.width: 1
        border.color: Theme.borderColor

        Column {
            id: heading
            anchors.left: parent.left
            anchors.leftMargin: 16
            anchors.right: close.left
            anchors.rightMargin: 6
            y: 14
            spacing: 3
            Text {
                width: parent.width
                text: root.title
                textFormat: Text.PlainText
                font.pixelSize: Theme.fontSizeBodyLarge
                font.weight: 600
                color: Theme.textColor
                wrapMode: Text.Wrap
                maximumLineCount: 4
                elide: Text.ElideRight
            }
            Text {
                width: parent.width
                visible: text.length > 0
                text: root.subtitle
                textFormat: Text.PlainText
                font.pixelSize: Theme.fontSizeLabel
                color: Theme.subtleTextColor
                wrapMode: Text.Wrap
                maximumLineCount: 3
                elide: Text.ElideRight
            }
        }
        IconButton {
            id: close
            anchors.right: parent.right
            anchors.rightMargin: 8
            y: 9
            iconName: "close"
            iconSize: 14
            label: "Close details"
            onClicked: root.closed()
        }

        Flickable {
            id: flick
            anchors.top: heading.bottom
            anchors.topMargin: 12
            anchors.bottom: footerRow.top
            anchors.bottomMargin: footerRow.visible ? 12 : 4
            width: parent.width
            contentHeight: column.height + 12
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            ScrollBar.vertical: AppScrollBar {}

            Column {
                id: column
                x: 16
                width: flick.width - 32
                spacing: root.contentSpacing
            }
        }

        Rectangle {
            anchors.bottom: footerRow.top
            anchors.bottomMargin: 12
            x: 1
            width: parent.width - 2
            height: 1
            color: Theme.borderColor
            visible: footerRow.visible && flick.contentHeight > flick.height
        }
        Flow {
            id: footerRow
            anchors.bottom: parent.bottom
            anchors.bottomMargin: visible ? 14 : 0
            x: 16
            width: parent.width - 32
            height: visible ? implicitHeight : 0
            visible: children.length > 0
            spacing: Theme.spacingSmall
        }
    }
}
