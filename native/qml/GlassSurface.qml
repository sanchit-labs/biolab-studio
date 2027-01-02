import QtQuick
import QtQuick.Effects

// The glass material: soft shadow, a blurred sample of whatever `backdrop`
// draws underneath, a translucent fill, a hairline edge and a faint inner
// highlight. Without a backdrop, or with software rendering, it falls back to
// a more opaque translucent fill.
Item {
    id: root

    property Item backdrop: null
    property bool liveBackdrop: true
    property bool raised: false
    property real radius: Theme.radiusFloating
    property color fill: raised ? Theme.glassPopoverFill : Theme.glassFillColor

    readonly property bool blurred: backdrop !== null && GraphicsInfo.api !== GraphicsInfo.Software
    readonly property int samplePad: 24

    // Call after moving the surface when the backdrop is not live.
    function refreshBackdrop() {
        if (blur.item)
            blur.item.refresh()
    }

    SoftShadow { raised: root.raised }

    Loader {
        id: blur
        active: root.blurred
        anchors.fill: parent
        anchors.margins: -root.samplePad

        sourceComponent: Item {
            function refresh() {
                var origin = root.backdrop.mapFromItem(root, 0, 0)
                sample.sourceRect = Qt.rect(origin.x - root.samplePad, origin.y - root.samplePad, width, height)
                sample.scheduleUpdate()
            }
            onWidthChanged: Qt.callLater(refresh)
            onHeightChanged: Qt.callLater(refresh)
            Component.onCompleted: Qt.callLater(refresh)

            Connections {
                target: root
                function onXChanged() { Qt.callLater(refresh) }
                function onYChanged() { Qt.callLater(refresh) }
            }

            ShaderEffectSource {
                id: sample
                anchors.fill: parent
                sourceItem: root.backdrop
                live: root.liveBackdrop
                textureSize: Qt.size(Math.max(1, width / 2), Math.max(1, height / 2))
                smooth: true
                visible: false
            }

            Item {
                id: mask
                anchors.fill: parent
                layer.enabled: true
                visible: false
                Rectangle {
                    anchors.fill: parent
                    anchors.margins: root.samplePad
                    radius: root.radius
                }
            }

            // The blur fades out where the sample runs past the backdrop, so a
            // solid base keeps the sharp content from showing there.
            Rectangle {
                anchors.fill: parent
                anchors.margins: root.samplePad
                radius: root.radius
                color: Theme.windowBackground
            }
            MultiEffect {
                anchors.fill: parent
                source: sample
                autoPaddingEnabled: false
                blurEnabled: true
                blur: 1
                blurMax: 48
                maskEnabled: true
                maskSource: mask
            }
        }
    }

    Rectangle {
        anchors.fill: parent
        radius: root.radius
        color: root.blurred ? root.fill : Qt.rgba(root.fill.r, root.fill.g, root.fill.b, 0.96)
        border.width: 1
        border.color: Theme.glassBorderColor
    }

    Rectangle {
        anchors.fill: parent
        anchors.margins: 1
        radius: root.radius - 1
        color: "transparent"
        border.width: 1
        border.color: Theme.glassHighlight
    }
}
