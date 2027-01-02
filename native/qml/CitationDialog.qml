import QtQuick

// Adds a citation by hand.
ModalDialog {
    id: root

    title: "Add citation"
    dialogWidth: 520

    function begin() {
        ;[titleField, authors, journal, doi, pmid].forEach(function (f) { f.text = "" })
        year.value = 0
        open()
        titleField.forceActiveFocus()
    }
    function save() {
        if (!titleField.text.trim().length)
            return
        if (Workspace.saveCitation({ title: titleField.text.trim(), authors: authors.text.trim(), journal: journal.text.trim(), year: year.value,
                                     doi: doi.text.trim().replace(/^https?:\/\/(dx\.)?doi\.org\//, ""), pmid: pmid.text.trim() }))
            close()
    }

    Column {
        width: parent.width
        spacing: 12

        FormField {
            width: parent.width
            label: "Title"
            AppTextField { id: titleField; width: parent.width; placeholderText: "Required"; onAccepted: root.save() }
        }
        FormField {
            width: parent.width
            label: "Authors"
            AppTextField { id: authors; width: parent.width; placeholderText: "Sanger F, Nicklen S, Coulson AR"; onAccepted: root.save() }
        }
        Row {
            width: parent.width
            spacing: 12
            FormField {
                width: parent.width - 96
                label: "Journal"
                AppTextField { id: journal; width: parent.width; onAccepted: root.save() }
            }
            FormField {
                width: 84
                label: "Year"
                NumberField { id: year; width: parent.width; to: 2100; blankAtZero: true; label: "Year" }
            }
        }
        Row {
            width: parent.width
            spacing: 12
            FormField {
                width: (parent.width - 12) * 0.6
                label: "DOI"
                AppTextField { id: doi; width: parent.width; mono: true; onAccepted: root.save() }
            }
            FormField {
                width: (parent.width - 12) * 0.4
                label: "PMID"
                AppTextField { id: pmid; width: parent.width; mono: true; onAccepted: root.save() }
            }
        }
    }

    footer: [
        SecondaryActionButton { text: "Cancel"; onClicked: root.close() },
        PrimaryActionButton { text: "Add citation"; enabled: titleField.text.trim().length > 0; onClicked: root.save() }
    ]
}
