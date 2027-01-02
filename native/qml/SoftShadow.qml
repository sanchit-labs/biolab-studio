import QtQuick

// Pre-rendered soft shadow for a 12-radius surface. Bitmaps rather than a live
// blur, so floating surfaces cost nothing extra on older graphics hardware.
BorderImage {
    id: root

    property bool raised: false
    readonly property int pad: raised ? 38 : 18

    anchors.fill: parent
    anchors.margins: -pad
    source: raised ? "../resources/shadow-popover.png" : "../resources/shadow-panel.png"
    border { left: root.pad + 18; right: root.pad + 18; top: root.pad + 18; bottom: root.pad + 18 }
    smooth: true
    opacity: (raised ? 0.3 : 0.15) * Theme.shadowStrength
}
