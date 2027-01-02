import QtQuick
import "js/Bio.js" as Bio

// Text of one downloaded record. Very long records are shown in part; Copy
// and Open always use the whole text.
ModalDialog {
    id: root

    property var record: ({})
    readonly property string fullText: record.text || ""
    readonly property int shownCharacters: 20000

    title: record.title || ""
    description: record.subtitle || ""
    dialogWidth: 820

    function show(next) {
        record = next
        open()
    }

    Column {
        width: parent.width
        spacing: 8

        CodeArea {
            width: parent.width
            height: Math.min(460, root.parent ? root.parent.height - 250 : 460)
            readOnly: true
            wrapMode: TextEdit.NoWrap
            text: root.fullText.substring(0, root.shownCharacters)
        }
        Text {
            width: parent.width
            visible: root.fullText.length > root.shownCharacters
            text: "Showing the first " + Bio.groupDigits(root.shownCharacters) + " of " + Bio.groupDigits(root.fullText.length)
                + " characters. Copy includes the full record."
            font.pixelSize: Theme.fontSizeLabel
            color: Theme.subtleTextColor
        }
    }

    footer: [
        SecondaryActionButton {
            text: "Copy"
            iconName: "copy"
            onClicked: Workspace.copy(root.fullText, "Record")
        },
        SecondaryActionButton {
            visible: !!root.record.importable
            text: "Open in Sequence Explorer"
            iconName: "sequence"
            onClicked: {
                root.close()
                Workspace.reportImport(Workspace.importText(root.fullText, "", root.record.origin || ""))
            }
        },
        PrimaryActionButton { text: "Done"; onClicked: root.close() }
    ]
}
