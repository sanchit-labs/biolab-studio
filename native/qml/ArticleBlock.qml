import QtQuick
import QtQuick.Controls.Basic
import "js/Bio.js" as Bio

// One heading, paragraph, caption, table or reference of an article.
Item {
    id: root

    property var block: ({ kind: "p", html: "" })
    property int fontSize: 15
    readonly property string kind: block.kind
    readonly property bool caption: kind === "figure" || kind === "table"
    readonly property bool tabular: kind === "table" && block.rows.length > 0

    implicitHeight: column.implicitHeight + column.y + (kind === "h" ? 8 : kind === "li" || kind === "ref" ? 8 : 14)

    function link(url, text) {
        return "<a href=\"" + Bio.escapeHtml(url) + "\" style=\"color:" + Theme.forestColor + "; text-decoration:none\">" + Bio.escapeHtml(text) + "</a>"
    }
    readonly property string body: {
        if (kind === "h")
            return block.html || Bio.escapeHtml(block.text)
        if (caption)
            return [block.label ? "<b>" + Bio.escapeHtml(block.label) + "</b>" : "", block.title, block.html]
                .filter(function (t) { return !!t }).join("&nbsp; ")
        if (kind === "ref")
            return Bio.escapeHtml(block.text) + (block.doi ? "&nbsp; " + link("https://doi.org/" + block.doi, "DOI") : "")
                + (block.pmid ? "&nbsp; " + link("https://pubmed.ncbi.nlm.nih.gov/" + block.pmid + "/", "PubMed") : "")
        return block.html
    }
    readonly property string tableHtml: {
        if (!tabular)
            return ""
        // Columns with long cells get a width to wrap in; the rest stay on one
        // line. Spans from the rows above shift the cells below them.
        var taken = {}, wide = {}
        var columns = block.rows.map(function (row, r) {
            var column = 0
            return row.map(function (cell) {
                while (taken[r + "," + column])
                    ++column
                var start = column
                for (var down = 0; down < cell.rowSpan; ++down)
                    for (var across = 0; across < cell.span; ++across)
                        taken[(r + down) + "," + (start + across)] = true
                column += cell.span
                if (cell.span === 1 && cell.length > 44)
                    wide[start] = true
                return start
            })
        })
        var rows = block.rows.map(function (row, r) {
            return "<tr>" + row.map(function (cell, i) {
                return "<td colspan=\"" + cell.span + "\" rowspan=\"" + cell.rowSpan + "\"" + (cell.span === 1 && wide[columns[r][i]] ? " width=\"260\"" : "")
                    + (cell.head ? " bgcolor=\"" + Theme.surfaceSecondary + "\"><b>" : ">") + cell.html + (cell.head ? "</b>" : "") + "</td>"
            }).join("") + "</tr>"
        })
        return "<table border=\"1\" cellspacing=\"0\" cellpadding=\"6\" style=\"border-collapse:collapse; border-color:" + Theme.borderColor + "\">" + rows.join("") + "</table>"
    }

    // Marks captions apart from the running text.
    Rectangle {
        visible: root.caption
        y: column.y
        width: 2
        height: column.height
        color: Theme.pastelGreen
    }
    Text {
        y: column.y
        width: column.x - 8
        visible: root.kind === "li" || root.kind === "ref"
        horizontalAlignment: Text.AlignRight
        text: (root.kind === "ref" ? root.block.label : root.block.mark) || ""
        font.pixelSize: words.font.pixelSize
        color: Theme.subtleTextColor
    }

    Column {
        id: column
        y: root.kind === "h" ? (root.block.level === 1 ? 22 : 12) : 0
        x: root.caption ? 14 : root.kind === "li" ? 24 * Math.min(4, root.block.depth) : root.kind === "ref" ? 38 : 0
        width: parent.width - x
        spacing: 10

        TextEdit {
            id: words
            width: parent.width
            text: root.kind === "h" ? root.body : "<div style=\"line-height:" + (root.caption || root.kind === "ref" ? 125 : 145) + "%\">" + root.body + "</div>"
            textFormat: TextEdit.RichText
            readOnly: true
            selectByMouse: true
            wrapMode: TextEdit.Wrap
            horizontalAlignment: root.kind === "formula" ? TextEdit.AlignHCenter : TextEdit.AlignLeft
            font.pixelSize: root.kind === "h" ? root.fontSize + [0, 5, 2, 0][Math.min(3, root.block.level)]
                          : root.caption || root.kind === "ref" ? root.fontSize - 2 : root.fontSize
            font.weight: root.kind === "h" ? 600 : 400
            color: root.caption || root.kind === "ref" ? Theme.subtleTextColor : Theme.textColor
            selectionColor: Theme.pastelGreen
            selectedTextColor: Theme.textColor
            Accessible.role: root.kind === "h" ? Accessible.Heading : Accessible.StaticText
            onLinkActivated: function (url) { Qt.openUrlExternally(url) }
            HoverHandler { cursorShape: words.hoveredLink.length ? Qt.PointingHandCursor : Qt.IBeamCursor }
        }
        Flickable {
            width: parent.width
            height: visible ? grid.implicitHeight + 10 : 0
            visible: root.tabular
            contentWidth: grid.contentWidth + 1
            flickableDirection: Flickable.HorizontalFlick
            boundsBehavior: Flickable.StopAtBounds
            clip: true
            ScrollBar.horizontal: AppScrollBar { orientation: Qt.Horizontal }

            TextEdit {
                id: grid
                // Column widths only apply inside a document of a set width;
                // the table itself takes what it needs of it.
                width: 6000
                text: root.tableHtml
                textFormat: TextEdit.RichText
                readOnly: true
                selectByMouse: true
                wrapMode: TextEdit.Wrap
                font.pixelSize: root.fontSize - 3
                color: Theme.textColor
                selectionColor: Theme.pastelGreen
                selectedTextColor: Theme.textColor
            }
        }
    }
}
