import QtQuick

// Error or note shown next to the thing it is about.
Rectangle {
    id: root

    property string text: ""
    property string tone: "bad"

    visible: text.length > 0
    implicitHeight: visible ? words.implicitHeight + 16 : 0
    radius: Theme.radiusControl
    color: tone === "bad" ? Theme.errorSurface : Theme.mintSurface

    Icon {
        x: 10
        y: 8
        width: 15
        height: 15
        name: "info"
        color: words.color
    }
    TextEdit {
        id: words
        anchors.left: parent.left
        anchors.leftMargin: 33
        anchors.right: parent.right
        anchors.rightMargin: 10
        y: 8
        text: root.text
        readOnly: true
        selectByMouse: true
        wrapMode: TextEdit.Wrap
        font.pixelSize: Theme.fontSizeNormal
        color: root.tone === "bad" ? Theme.errorColor : Theme.forestColor
        selectionColor: Theme.pastelGreen
    }
}
