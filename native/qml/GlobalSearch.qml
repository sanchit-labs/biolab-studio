import QtQuick
import QtQuick.Controls.Basic
import "js/Bio.js" as Bio

// Finds sections, loaded sequences and recent projects as you type, and passes
// the same words on to the database and literature searches.
SearchField {
    id: root

    property int highlighted: 0
    readonly property string term: text.trim()
    readonly property var matches: {
        if (!term.length)
            return []
        var needle = term.toLowerCase()
        var has = function (s) { return String(s || "").toLowerCase().indexOf(needle) >= 0 }
        var found = []
        appController.sections.filter(has).slice(0, 3).forEach(function (s) {
            found.push({ text: Workspace.sectionLabel(s), icon: "arrow-right", run: function () { appController.navigate(s) } })
        })
        Workspace.sequences.filter(function (s) { return has(s.name) || has(s.accession) || has(s.title) || has(s.organism) }).slice(0, 4).forEach(function (s) {
            found.push({ text: s.accession || s.name, detail: s.title || Bio.lengthText(s.length, s.type), icon: "sequence", run: function () {
                Workspace.selectedSequence = s.uid
                appController.navigate("Sequence Explorer")
            } })
        })
        appController.recentProjects.filter(function (p) { return has(p.name) }).slice(0, 3).forEach(function (p) {
            found.push({ text: p.name, detail: Workspace.displayPath(p.directory), icon: "folder", run: function () {
                if (Workspace.openProject(p.directory))
                    appController.navigate("Research Projects")
            } })
        })
        found.push({ text: "Search databases for “" + term + "”", icon: "database", run: function () { Workspace.searchDatabases(root.term) } })
        found.push({ text: "Search literature for “" + term + "”", icon: "literature", run: function () { Workspace.searchLiterature(root.term) } })
        return found
    }

    function choose(index) {
        var match = matches[index]
        if (!match)
            return
        match.run()
        clear()
        focus = false
    }

    placeholderText: "Search"
    implicitHeight: 28
    onTextChanged: highlighted = 0
    onAccepted: choose(highlighted)
    Keys.onDownPressed: highlighted = Math.min(matches.length - 1, highlighted + 1)
    Keys.onUpPressed: highlighted = Math.max(0, highlighted - 1)
    Keys.onEscapePressed: { clear(); focus = false }

    background: Rectangle {
        radius: Theme.radiusControl
        color: root.activeFocus ? Theme.surfaceColor : Theme.glassField
        border.width: root.activeFocus ? 1.5 : 0
        border.color: Theme.accentColor
        Behavior on color { ColorAnimation { duration: Theme.animationFast } }

        Text {
            anchors.right: parent.right
            anchors.rightMargin: 9
            anchors.verticalCenter: parent.verticalCenter
            visible: !root.activeFocus && !root.text.length
            text: Workspace.shortcutHint("K")
            font.pixelSize: Theme.fontSizeCaption
            color: Theme.placeholderColor
        }
    }

    GlassPopover {
        y: root.height + 8
        width: Math.max(root.width, 320)
        x: (root.width - width) / 2
        visible: root.activeFocus && root.matches.length > 0
        closePolicy: Popup.CloseOnPressOutsideParent    // the field handles Escape
        contentItem: Column {
            Repeater {
                model: root.matches
                MenuRow {
                    required property int index
                    required property var modelData
                    width: parent.width
                    text: modelData.text
                    detail: modelData.detail || ""
                    iconName: modelData.icon
                    highlighted: index === root.highlighted
                    onClicked: root.choose(index)
                }
            }
        }
    }
}
