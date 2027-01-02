import QtQuick
import QtQuick.Controls.Basic

// Virtualised table. `columns` entries: { title, key, width | fill, mono,
// align, hideBelow, format(row), sortKey }. `currentRow` and `activated` use
// positions in `rows`, whatever order the table is sorted in.
FocusScope {
    id: root

    property var columns: []
    property var rows: []
    property int currentRow: -1
    property int sortColumn: -1
    property bool sortDescending: false
    property var order: []
    signal picked(int row)
    signal activated(int row)

    readonly property var shownPositions: columns.map(function (c, i) { return i })
        .filter(function (i) { return !columns[i].hideBelow || width >= columns[i].hideBelow })
    readonly property var shownColumns: shownPositions.map(function (i) { return columns[i] })
    readonly property int edge: 16
    readonly property int gap: 14
    readonly property real flexible: {
        var used = 2 * edge + gap * Math.max(0, shownColumns.length - 1), share = 0
        shownColumns.forEach(function (c, i) {
            used += trailing(i)
            if (c.fill) share += c.fill; else used += c.width
        })
        return share > 0 ? Math.max(40, (width - used) / share) : 0
    }

    // Right-aligned text needs more room before the left-aligned column after it.
    function trailing(at) {
        return shownColumns[at].align === "right" && at < shownColumns.length - 1 ? 14 : 0
    }
    function columnWidth(at) {
        var column = shownColumns[at]
        return column ? (column.fill ? flexible * column.fill : column.width) + trailing(at) : 0
    }

    function reorder() {
        var result = rows.map(function (r, i) { return i })
        var column = columns[sortColumn]
        if (column) {
            var key = column.sortKey || column.key
            var direction = sortDescending ? -1 : 1
            result.sort(function (a, b) {
                var x = rows[a][key], y = rows[b][key]
                if (typeof x === "number" && typeof y === "number")
                    return direction * (x - y) || a - b
                return direction * String(x || "").localeCompare(String(y || "")) || a - b
            })
        }
        order = result
    }
    onRowsChanged: reorder()
    onSortColumnChanged: reorder()
    onSortDescendingChanged: reorder()

    function step(by) {
        if (!order.length)
            return
        var at = order.indexOf(currentRow)
        at = at < 0 ? 0 : Math.max(0, Math.min(order.length - 1, at + by))
        picked(order[at])
        list.positionViewAtIndex(at, ListView.Contain)
    }
    Keys.onDownPressed: step(1)
    Keys.onUpPressed: step(-1)
    Keys.onReturnPressed: if (currentRow >= 0) activated(currentRow)

    Row {
        id: header
        x: root.edge
        height: 32
        spacing: root.gap

        Repeater {
            model: root.shownColumns

            AbstractButton {
                id: head
                required property var modelData
                required property int index
                readonly property int position: root.shownPositions[index]
                readonly property bool sorted: position === root.sortColumn

                width: root.columnWidth(index)
                height: header.height
                rightPadding: root.trailing(index)
                hoverEnabled: true
                focusPolicy: Qt.NoFocus
                text: modelData.title
                Accessible.name: "Sort by " + text
                onClicked: {
                    if (!sorted) {
                        root.sortDescending = false
                        root.sortColumn = position
                    } else if (!root.sortDescending) {
                        root.sortDescending = true
                    } else {
                        root.sortColumn = -1
                    }
                }
                contentItem: Item {
                    Row {
                        anchors.verticalCenter: parent.verticalCenter
                        anchors.right: head.modelData.align === "right" ? parent.right : undefined
                        spacing: 3
                        Text {
                            width: Math.min(implicitWidth, head.availableWidth - (head.sorted ? 13 : 0))
                            text: head.text
                            font.pixelSize: Theme.fontSizeLabel
                            font.weight: 500
                            color: head.hovered || head.sorted ? Theme.textColor : Theme.subtleTextColor
                            elide: Text.ElideRight
                        }
                        Icon {
                            anchors.verticalCenter: parent.verticalCenter
                            visible: head.sorted
                            width: 10
                            height: 10
                            name: root.sortDescending ? "chevron-down" : "chevron-up"
                            color: Theme.accentColor
                        }
                    }
                }
            }
        }
    }
    Rectangle {
        anchors.top: header.bottom
        width: parent.width
        height: 1
        color: Theme.borderColor
    }

    ListView {
        id: list
        anchors.fill: parent
        anchors.topMargin: header.height + 1
        anchors.bottomMargin: 4
        topMargin: 4
        bottomMargin: 4
        clip: true
        activeFocusOnTab: true
        boundsBehavior: Flickable.StopAtBounds
        model: root.order.length
        ScrollBar.vertical: AppScrollBar {}

        delegate: AbstractButton {
            id: row
            required property int index
            readonly property int source: index < root.order.length ? root.order[index] : -1
            readonly property var record: root.rows[source] || ({})
            readonly property bool selected: source === root.currentRow

            width: list.width
            height: Theme.rowHeight
            hoverEnabled: true
            focusPolicy: Qt.NoFocus
            onClicked: {
                root.forceActiveFocus()
                root.picked(source)
            }
            onDoubleClicked: root.activated(source)

            background: Item {
                Rectangle {
                    anchors.fill: parent
                    anchors.leftMargin: 9
                    anchors.rightMargin: 9
                    radius: 6
                    color: row.selected ? Theme.rowSelected : row.hovered ? Theme.rowHover : "transparent"
                }
                Rectangle {
                    x: root.edge
                    width: parent.width - 2 * root.edge
                    anchors.bottom: parent.bottom
                    height: 1
                    color: Theme.borderColor
                    opacity: row.selected || row.hovered || row.index === list.count - 1 ? 0 : 0.7
                }
            }
            contentItem: Item {
                Row {
                    x: root.edge
                    height: parent.height
                    spacing: root.gap

                    Repeater {
                        model: root.shownColumns

                        Text {
                            required property var modelData
                            required property int index
                            readonly property string value: {
                                var v = modelData.format ? modelData.format(row.record) : row.record[modelData.key]
                                return v === undefined || v === null ? "" : String(v)
                            }
                            width: root.columnWidth(index)
                            height: row.height
                            rightPadding: root.trailing(index)
                            verticalAlignment: Text.AlignVCenter
                            horizontalAlignment: modelData.align === "right" ? Text.AlignRight : Text.AlignLeft
                            text: value.length ? value : "—"
                            textFormat: Text.PlainText
                            font.family: modelData.mono ? Theme.fontFamilyMono : Qt.application.font.family
                            font.pixelSize: modelData.mono ? Theme.fontSizeLabel : Theme.fontSizeNormal
                            color: !value.length ? Theme.placeholderColor : modelData.quiet ? Theme.subtleTextColor : Theme.textColor
                            elide: Text.ElideRight
                        }
                    }
                }
            }
        }
    }
}
