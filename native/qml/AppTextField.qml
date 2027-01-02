import QtQuick
import QtQuick.Controls.Basic

TextField {
    id: root

    property bool mono: false

    implicitHeight: Theme.controlHeight
    implicitWidth: 200
    leftPadding: 10
    rightPadding: 10
    topPadding: 0
    bottomPadding: 0
    verticalAlignment: TextInput.AlignVCenter
    font.pixelSize: Theme.fontSizeNormal
    font.family: mono ? Theme.fontFamilyMono : Qt.application.font.family
    color: Theme.textColor
    placeholderTextColor: Theme.placeholderColor
    selectionColor: Theme.pastelGreen
    selectedTextColor: Theme.textColor
    selectByMouse: true
    opacity: enabled ? 1 : 0.5
    Accessible.name: placeholderText

    background: FieldBackground { active: root.activeFocus; hovered: root.hovered }
}
