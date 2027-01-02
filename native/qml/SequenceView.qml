import QtQuick
import QtQuick.Controls.Basic
import "js/Bio.js" as Bio

// Monospaced sequence in blocks of ten with positions on the left. Only the
// visible lines exist, so chromosome-sized records scroll normally.
// `highlights` are [{ start, end }] ranges, 1-based and inclusive.
Item {
    id: root

    property string sequence: ""
    property var highlights: []
    property int fontSize: Theme.fontSizeLabel
    property int edge: 14

    readonly property real cell: metrics.advanceWidth / 50
    readonly property real gutter: Bio.groupDigits(sequence.length).length * cell + 16
    readonly property int perLine: Math.max(10, Math.floor((width - 2 * edge - gutter) / (cell * 11)) * 10)

    function reveal(position) {
        list.positionViewAtIndex(Math.floor((position - 1) / perLine), ListView.Center)
    }

    TextMetrics {
        id: metrics
        font.family: Theme.fontFamilyMono
        font.pixelSize: root.fontSize
        text: "ACGTACGTACACGTACGTACACGTACGTACACGTACGTACACGTACGTAC"
    }

    ListView {
        id: list
        anchors.fill: parent
        clip: true
        topMargin: 10
        bottomMargin: 10
        boundsBehavior: Flickable.StopAtBounds
        model: Math.ceil(root.sequence.length / root.perLine)
        ScrollBar.vertical: AppScrollBar {}

        delegate: Item {
            id: line
            required property int index
            readonly property int first: index * root.perLine + 1
            readonly property int last: Math.min(first + root.perLine - 1, root.sequence.length)
            readonly property var marks: root.highlights.filter(function (h) { return h.end >= line.first && h.start <= line.last })

            // Left edge of a position, allowing for the gap after each ten.
            function offset(position) {
                var i = position - first
                return (i + Math.floor(i / 10)) * root.cell
            }

            width: list.width
            height: root.fontSize + 9

            Text {
                x: root.edge
                width: root.gutter - 16
                height: parent.height
                verticalAlignment: Text.AlignVCenter
                horizontalAlignment: Text.AlignRight
                text: Bio.groupDigits(line.first)
                font.family: Theme.fontFamilyMono
                font.pixelSize: root.fontSize - 1
                color: Theme.placeholderColor
            }
            Repeater {
                model: line.marks
                Rectangle {
                    required property var modelData
                    readonly property int from: Math.max(modelData.start, line.first)
                    readonly property int to: Math.min(modelData.end, line.last)
                    x: root.edge + root.gutter + line.offset(from) - 1
                    width: line.offset(to) - line.offset(from) + root.cell + 2
                    y: 1
                    height: line.height - 2
                    radius: 3
                    color: Theme.pastelGreen
                }
            }
            Text {
                x: root.edge + root.gutter
                height: parent.height
                verticalAlignment: Text.AlignVCenter
                text: root.sequence.substring(line.first - 1, line.last).replace(/(.{10})(?=.)/g, "$1 ")
                textFormat: Text.PlainText
                font.family: Theme.fontFamilyMono
                font.pixelSize: root.fontSize
                color: Theme.textColor
            }
        }
    }
}
