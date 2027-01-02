import QtQuick
import QtQuick.Controls.Basic
import "js/Papers.js" as Papers

// One publication in a result list: title, authors, source and the start of
// its abstract.
AbstractButton {
    id: root

    property var paper: ({})
    property bool selected: false
    property bool last: false

    implicitHeight: lines.implicitHeight + 24
    hoverEnabled: true
    focusPolicy: Qt.NoFocus
    Accessible.name: paper.title || ""

    contentItem: Item {
        Column {
            id: lines
            x: 16
            y: 12
            width: parent.width - 32
            spacing: 3

            Text {
                width: parent.width
                text: root.paper.title || "Untitled"
                textFormat: Text.PlainText
                font.pixelSize: 14
                font.weight: 600
                color: Theme.textColor
                wrapMode: Text.Wrap
                maximumLineCount: 2
                elide: Text.ElideRight
            }
            Text {
                width: parent.width
                visible: text.length > 0
                text: Papers.firstAuthors(root.paper.authors, 6)
                textFormat: Text.PlainText
                font.pixelSize: Theme.fontSizeLabel
                color: Theme.subtleTextColor
                elide: Text.ElideRight
            }
            Text {
                width: parent.width
                text: [root.paper.journal, root.paper.date, root.paper.kind, root.paper.pmid ? "PMID " + root.paper.pmid : "",
                       root.paper.pmcid ? "Full text in PMC" : ""].filter(function (t) { return !!t }).join("  ·  ")
                textFormat: Text.PlainText
                font.pixelSize: Theme.fontSizeLabel
                color: Theme.forestColor
                elide: Text.ElideRight
            }
            Text {
                width: parent.width
                topPadding: 2
                visible: text.length > 0
                text: (root.paper.abstractText || "").replace(/\n/g, " ").substring(0, 600)
                textFormat: Text.PlainText
                font.pixelSize: Theme.fontSizeNormal
                lineHeight: 1.15
                color: Theme.textColor
                opacity: 0.86
                wrapMode: Text.Wrap
                maximumLineCount: 2
                elide: Text.ElideRight
            }
        }
    }
    background: Item {
        Rectangle {
            anchors.fill: parent
            anchors.leftMargin: 6
            anchors.rightMargin: 6
            radius: 6
            color: root.selected ? Theme.rowSelected : root.hovered ? Theme.rowHover : "transparent"
        }
        Rectangle {
            x: 16
            width: parent.width - 32
            anchors.bottom: parent.bottom
            height: 1
            color: Theme.borderColor
            visible: !root.last && !root.selected && !root.hovered
        }
    }
}
