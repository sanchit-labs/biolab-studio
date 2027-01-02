import QtQuick
import QtQuick.Shapes
import "js/IconPaths.js" as Glyphs

// Outline glyph. Paths live in js/IconPaths.js; the stroke keeps the same
// point weight whatever size the icon is drawn at.
Item {
    id: root

    property string name: ""
    property color color: Theme.textColor
    property real weight: 1.35

    implicitWidth: 17
    implicitHeight: 17

    Shape {
        width: 24
        height: 24
        scale: root.width / 24
        transformOrigin: Item.TopLeft
        preferredRendererType: Shape.CurveRenderer
        visible: root.name.length > 0

        ShapePath {
            strokeColor: root.color
            strokeWidth: root.weight * 24 / Math.max(1, root.width)
            fillColor: "transparent"
            capStyle: ShapePath.RoundCap
            joinStyle: ShapePath.RoundJoin
            PathSvg { path: Glyphs.paths[root.name] || "" }
        }
    }
}
