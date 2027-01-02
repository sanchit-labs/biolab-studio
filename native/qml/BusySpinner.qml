import QtQuick
import QtQuick.Shapes

// Thin progress arc, running only while it is visible. With reduced motion it
// stays still and the accompanying text carries the state.
Item {
    id: root

    property color color: Theme.accentColor

    implicitWidth: 14
    implicitHeight: 14

    Shape {
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer

        ShapePath {
            strokeColor: root.color
            strokeWidth: 1.6
            fillColor: "transparent"
            capStyle: ShapePath.RoundCap
            PathAngleArc {
                centerX: root.width / 2
                centerY: root.height / 2
                radiusX: root.width / 2 - 1
                radiusY: root.height / 2 - 1
                startAngle: 0
                sweepAngle: 260
            }
        }

        RotationAnimation on rotation {
            running: root.visible && !Theme.reduceMotion
            from: 0
            to: 360
            duration: 900
            loops: Animation.Infinite
        }
    }
}
