import QtQuick
import "js/Bio.js" as Bio

ModalDialog {
    id: root

    title: "Paste sequence"
    description: "FASTA, FASTQ, GenBank, EMBL or a plain sequence. Several records can be pasted at once."
    dialogWidth: 640

    function begin() {
        input.text = ""
        problem.text = ""
        format.currentIndex = 0
        open()
        input.textArea.forceActiveFocus()
    }

    Column {
        width: parent.width
        spacing: 12

        CodeArea {
            id: input
            width: parent.width
            height: 240
            placeholderText: ">sequence name\nACGT…"
            onTextChanged: problem.text = ""
        }
        Row {
            spacing: 10
            Text {
                height: format.height
                verticalAlignment: Text.AlignVCenter
                text: "Format"
                font.pixelSize: Theme.fontSizeNormal
                color: Theme.subtleTextColor
            }
            GlassDropdown {
                id: format
                width: 190
                label: "Format"
                model: ["Detect automatically", "FASTA", "FASTQ", "GenBank", "EMBL", "Plain sequence"]
            }
            Text {
                readonly property string found: Bio.detectFormat(input.text)
                height: format.height
                verticalAlignment: Text.AlignVCenter
                visible: format.currentIndex === 0 && input.text.trim().length > 0
                text: found.length ? found + " detected" : "Format not recognised"
                font.pixelSize: Theme.fontSizeLabel
                color: Theme.subtleTextColor
            }
        }
        InlineMessage { id: problem; width: parent.width }
    }

    footer: [
        SecondaryActionButton { text: "Cancel"; onClicked: root.close() },
        PrimaryActionButton {
            text: "Import"
            enabled: input.text.trim().length > 0
            onClicked: {
                var outcome = Workspace.importText(input.text, format.currentText, "Pasted")
                if (outcome.error.length) {
                    problem.text = outcome.error
                    return
                }
                root.close()
                Workspace.reportImport(outcome)
            }
        }
    ]
}
