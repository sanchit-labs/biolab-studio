import QtQuick
import QtQuick.Controls.Basic

// Monospaced multi-line text on a solid field, editable or read-only.
Item {
    id: root

    property alias text: area.text
    property alias placeholderText: area.placeholderText
    property alias readOnly: area.readOnly
    property alias wrapMode: area.wrapMode
    property alias textArea: area
    property bool mono: true

    implicitHeight: 120

    FieldBackground { anchors.fill: parent; active: area.activeFocus && !area.readOnly }

    ScrollView {
        id: view
        anchors.fill: parent
        anchors.margins: 1
        clip: true
        ScrollBar.vertical: AppScrollBar { parent: view; anchors.right: parent.right; height: parent.height }
        ScrollBar.horizontal: AppScrollBar { parent: view; anchors.bottom: parent.bottom; width: parent.width; orientation: Qt.Horizontal }

        TextArea {
            id: area
            leftPadding: 10
            rightPadding: 12
            topPadding: 8
            bottomPadding: 8
            font.family: root.mono ? Theme.fontFamilyMono : Qt.application.font.family
            font.pixelSize: root.mono ? Theme.fontSizeLabel : Theme.fontSizeNormal
            color: Theme.textColor
            placeholderTextColor: Theme.placeholderColor
            selectionColor: Theme.pastelGreen
            selectedTextColor: Theme.textColor
            selectByMouse: true
            wrapMode: root.mono ? TextEdit.WrapAnywhere : TextEdit.Wrap
            background: null
            Accessible.name: placeholderText
        }
    }
}
