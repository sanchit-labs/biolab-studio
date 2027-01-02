import QtQuick
import QtQuick.Controls.Basic
import "js/Bio.js" as Bio

// Aligned pair in wrapped blocks. Positions are columns of the alignment, not
// positions in either input, because the aligner does not report offsets.
Item {
    id: root

    property string first: ""
    property string second: ""
    property int fontSize: Theme.fontSizeLabel

    readonly property real cell: metrics.advanceWidth / 50
    readonly property real gutter: Math.max(3, Bio.groupDigits(first.length).length) * cell + 16
    readonly property int perLine: Math.max(20, Math.floor((width - 28 - gutter) / cell / 10) * 10)

    TextMetrics {
        id: metrics
        font.family: Theme.fontFamilyMono
        font.pixelSize: root.fontSize
        text: "ACGTACGTACACGTACGTACACGTACGTACACGTACGTACACGTACGTAC"
    }

    ListView {
        anchors.fill: parent
        clip: true
        topMargin: 10
        bottomMargin: 4
        boundsBehavior: Flickable.StopAtBounds
        model: Math.ceil(root.first.length / root.perLine)
        ScrollBar.vertical: AppScrollBar {}

        delegate: Item {
            id: block
            required property int index
            readonly property int from: index * root.perLine
            readonly property string a: root.first.substring(from, from + root.perLine)
            readonly property string b: root.second.substring(from, from + root.perLine)
            readonly property string marks: {
                var out = ""
                for (var i = 0; i < a.length; ++i)
                    out += a.charAt(i) === b.charAt(i) && a.charAt(i) !== "-" ? "|" : " "
                return out
            }

            width: ListView.view.width
            height: lines.implicitHeight + 14

            Text {
                x: 14
                width: root.gutter - 16
                horizontalAlignment: Text.AlignRight
                text: Bio.groupDigits(block.from + 1)
                font.family: Theme.fontFamilyMono
                font.pixelSize: root.fontSize - 1
                color: Theme.placeholderColor
            }
            Column {
                id: lines
                x: 14 + root.gutter
                Repeater {
                    model: [block.a, block.marks, block.b]
                    Text {
                        required property string modelData
                        required property int index
                        text: modelData
                        textFormat: Text.PlainText
                        font.family: Theme.fontFamilyMono
                        font.pixelSize: root.fontSize
                        color: index === 1 ? Theme.accentColor : Theme.textColor
                    }
                }
            }
        }
    }
}
