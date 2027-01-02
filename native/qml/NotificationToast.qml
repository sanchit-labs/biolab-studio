import QtQuick

// Brief confirmation at the bottom of the window. Errors stay longer.
Item {
    id: root

    property string text: ""
    property string tone: "good"

    function show(message, messageTone) {
        text = message
        tone = messageTone || "good"
        opacity = 1
        timer.interval = tone === "bad" ? 7000 : 3200
        timer.restart()
    }

    width: Math.min(460, label.implicitWidth + 60)
    height: label.height + 20
    opacity: 0
    visible: opacity > 0
    Behavior on opacity { NumberAnimation { duration: Theme.animationMedium; easing.type: Theme.easingStandard } }
    Accessible.role: Accessible.AlertMessage
    Accessible.name: text

    Timer { id: timer; onTriggered: root.opacity = 0 }

    GlassSurface { anchors.fill: parent; raised: true }
    Icon {
        x: 14
        anchors.verticalCenter: parent.verticalCenter
        width: 15
        height: 15
        name: root.tone === "bad" ? "info" : "check"
        color: root.tone === "bad" ? Theme.errorColor : Theme.accentColor
    }
    Text {
        id: label
        x: 38
        width: Math.min(implicitWidth, 400)
        anchors.verticalCenter: parent.verticalCenter
        text: root.text
        textFormat: Text.PlainText
        font.pixelSize: Theme.fontSizeNormal
        color: Theme.textColor
        wrapMode: Text.Wrap
    }
    TapHandler { onTapped: root.opacity = 0 }
}
