import QtQuick

// Asks before something is removed.
ModalDialog {
    id: root

    property string actionText: ""
    property var action: null

    dialogWidth: 400

    function ask(question, explanation, buttonText, callback) {
        title = question
        description = explanation
        actionText = buttonText
        action = callback
        open()
    }

    footer: [
        SecondaryActionButton { text: "Cancel"; onClicked: root.close() },
        PrimaryActionButton {
            text: root.actionText
            onClicked: {
                root.close()
                root.action()
            }
        }
    ]
}
