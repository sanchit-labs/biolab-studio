import QtQuick

// Label/value pairs with selectable values. Entries: { label, value, mono,
// link }. An entry with no value shows a dash unless `optional` is set.
Column {
    id: root

    property var entries: []
    property int labelWidth: 92

    spacing: 8

    Repeater {
        model: root.entries.filter(function (e) { return !e.optional || String(e.value || "").length > 0 })

        Item {
            id: row
            required property var modelData
            readonly property string value: modelData.value === undefined || modelData.value === null ? "" : String(modelData.value)

            width: root.width
            height: Math.max(label.implicitHeight, field.implicitHeight)

            Text {
                id: label
                width: root.labelWidth - 10
                text: row.modelData.label
                font.pixelSize: Theme.fontSizeLabel
                lineHeight: 1.1
                color: Theme.subtleTextColor
                wrapMode: Text.WordWrap
            }
            TextEdit {
                id: field
                x: root.labelWidth
                width: parent.width - x
                text: row.value.length ? row.value : "—"
                readOnly: true
                selectByMouse: true
                wrapMode: TextEdit.Wrap
                textFormat: TextEdit.PlainText
                font.family: row.modelData.mono ? Theme.fontFamilyMono : Qt.application.font.family
                font.pixelSize: row.modelData.mono ? Theme.fontSizeLabel : Theme.fontSizeNormal
                color: !row.value.length ? Theme.placeholderColor : row.modelData.link ? Theme.forestColor : Theme.textColor
                selectionColor: Theme.pastelGreen
                selectedTextColor: Theme.textColor

                HoverHandler {
                    enabled: !!row.modelData.link
                    cursorShape: Qt.PointingHandCursor
                }
                TapHandler {
                    enabled: !!row.modelData.link
                    onTapped: Qt.openUrlExternally(row.modelData.link)
                }
            }
        }
    }
}
