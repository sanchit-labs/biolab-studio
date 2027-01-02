import QtQuick

// Text field with a search glyph and a clear button.
AppTextField {
    id: root

    signal cleared()

    leftPadding: 30
    rightPadding: text.length ? 28 : 10

    Icon {
        x: 9
        anchors.verticalCenter: parent.verticalCenter
        width: 14
        height: 14
        name: "search"
        color: Theme.mutedTextColor
    }

    IconButton {
        anchors.right: parent.right
        anchors.rightMargin: 4
        anchors.verticalCenter: parent.verticalCenter
        width: 20
        height: 20
        visible: root.text.length > 0 && root.enabled
        iconName: "close"
        iconSize: 11
        label: "Clear"
        focusPolicy: Qt.NoFocus
        onClicked: {
            root.clear()
            root.cleared()
        }
    }
}
