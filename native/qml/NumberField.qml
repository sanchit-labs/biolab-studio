import QtQuick
import QtQuick.Controls.Basic

// Compact editable number with step buttons. `blankAtZero` shows an empty
// field (and the hint) for 0, for optional values such as a year.
SpinBox {
    id: root

    property string hint: ""
    property bool blankAtZero: false
    property string label: hint

    signal accepted()

    editable: true
    implicitWidth: 84
    implicitHeight: Theme.controlHeight
    leftPadding: 10
    rightPadding: 24
    topPadding: 0
    bottomPadding: 0
    font.pixelSize: Theme.fontSizeNormal
    hoverEnabled: true
    Accessible.name: label
    textFromValue: function (v) { return root.blankAtZero && v === 0 ? "" : String(v) }
    valueFromText: function (t) { return parseInt(t) || (root.blankAtZero ? 0 : root.from) }
    validator: RegularExpressionValidator { regularExpression: /\d{0,7}/ }

    contentItem: TextInput {
        text: root.displayText
        font: root.font
        color: Theme.textColor
        selectionColor: Theme.pastelGreen
        selectedTextColor: Theme.textColor
        verticalAlignment: TextInput.AlignVCenter
        readOnly: !root.editable
        validator: root.validator
        inputMethodHints: Qt.ImhDigitsOnly
        selectByMouse: true
        onAccepted: {
            root.value = root.valueFromText(text, root.locale)
            root.accepted()
        }

        Text {
            anchors.verticalCenter: parent.verticalCenter
            visible: !parent.text.length && root.hint.length > 0
            text: root.hint
            font: root.font
            color: Theme.placeholderColor
        }
    }

    component Step: Item {
        id: step
        property string glyph
        property bool on
        implicitWidth: 18
        implicitHeight: root.height / 2 - 2
        x: root.width - width - 4
        Icon {
            anchors.centerIn: parent
            width: 9
            height: 9
            name: step.glyph
            color: step.on ? Theme.textColor : Theme.mutedTextColor
        }
    }
    up.indicator: Step { y: 2; glyph: "chevron-up"; on: root.up.hovered }
    down.indicator: Step { y: root.height / 2; glyph: "chevron-down"; on: root.down.hovered }

    background: FieldBackground { active: root.contentItem.activeFocus; hovered: root.hovered }
}
