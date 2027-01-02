import QtQuick
import QtQuick.Controls.Basic

// Solid closed control; the list that opens from it is a glass surface.
ComboBox {
    id: root

    property string label: ""

    implicitHeight: Theme.controlHeight
    implicitWidth: 170
    leftPadding: 10
    rightPadding: 26
    font.pixelSize: Theme.fontSizeNormal
    hoverEnabled: true
    opacity: enabled ? 1 : 0.5
    Accessible.name: label

    contentItem: Text {
        text: root.displayText
        font: root.font
        color: Theme.textColor
        elide: Text.ElideRight
        verticalAlignment: Text.AlignVCenter
    }
    indicator: Icon {
        x: root.width - width - 9
        y: (root.height - height) / 2
        width: 12
        height: 12
        name: "chevron-down"
        color: Theme.mutedTextColor
    }
    background: FieldBackground { active: root.visualFocus || root.popup.visible; hovered: root.hovered }

    delegate: MenuRow {
        required property int index
        required property var modelData
        width: ListView.view ? ListView.view.width : 0
        text: root.textRole ? modelData[root.textRole] : modelData
        ticked: index === root.currentIndex
        highlighted: index === root.highlightedIndex
        onClicked: {
            root.currentIndex = index
            root.activated(index)
            root.popup.close()
        }
    }

    popup: GlassPopover {
        y: root.height + 4
        width: Math.max(root.width, 180)
        contentItem: ListView {
            clip: true
            implicitHeight: Math.min(contentHeight, 320)
            model: root.popup.visible ? root.delegateModel : null
            currentIndex: root.highlightedIndex
            boundsBehavior: Flickable.StopAtBounds
            ScrollBar.vertical: AppScrollBar {}
        }
    }
}
