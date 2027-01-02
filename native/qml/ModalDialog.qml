import QtQuick
import QtQuick.Controls.Basic

// Centred dialog on a solid raised surface. `footer` holds the buttons.
Popup {
    id: root

    property string title: ""
    property string description: ""
    property int dialogWidth: 480
    default property alias content: body.data
    property alias footer: footerRow.data
    property alias footerLeft: footerLeftRow.data

    parent: Overlay.overlay
    x: Math.round((parent.width - width) / 2)
    y: Math.round(Math.max(24, (parent.height - height) * 0.42))
    width: Math.min(dialogWidth, parent.width - 48)
    padding: 0
    modal: true
    focus: true
    closePolicy: Popup.CloseOnEscape

    onAboutToShow: Workspace.openDialogs += 1
    onClosed: Workspace.openDialogs -= 1

    Overlay.modal: Rectangle {
        color: Theme.scrimColor
        Behavior on opacity { NumberAnimation { duration: Theme.animationFast } }
    }
    enter: Transition {
        NumberAnimation { property: "opacity"; from: 0; to: 1; duration: Theme.animationMedium; easing.type: Theme.easingStandard }
    }
    exit: Transition {
        NumberAnimation { property: "opacity"; from: 1; to: 0; duration: Theme.animationFast; easing.type: Theme.easingStandard }
    }

    background: Item {
        SoftShadow { raised: true }
        Rectangle {
            anchors.fill: parent
            radius: Theme.radiusFloating
            color: Theme.surfaceColor
            border.width: 1
            border.color: Theme.borderColor
        }
    }

    contentItem: Item {
        implicitHeight: body.y + body.childrenRect.height + footerRow.height + 2 * 20

        Column {
            id: heading
            x: 20
            y: 18
            width: parent.width - 40
            spacing: 4
            Text {
                width: parent.width
                text: root.title
                font.pixelSize: Theme.fontSizeSection
                font.weight: 600
                color: Theme.textColor
                elide: Text.ElideRight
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
        Item {
            id: body
            x: 20
            y: heading.y + heading.height + 16
            width: parent.width - 40
            height: parent.height - y - footerRow.height - 2 * 20
        }
        Row {
            id: footerLeftRow
            x: 20
            anchors.bottom: parent.bottom
            anchors.bottomMargin: 20
            spacing: Theme.spacingSmall
        }
        Row {
            id: footerRow
            anchors.right: parent.right
            anchors.rightMargin: 20
            anchors.bottom: parent.bottom
            anchors.bottomMargin: 20
            spacing: Theme.spacingSmall
        }
    }
}
