import QtQuick
import QtQuick.Controls.Basic

// A GlassPopover holding MenuRows, with keyboard navigation. It handles Escape
// itself because a CloseOnEscape popup blocks the shortcuts listed in its rows.
GlassPopover {
    id: root

    default property alias rows: list.data

    focus: true
    closePolicy: Popup.CloseOnPressOutsideParent
    onAboutToShow: list.mark(null)

    contentItem: Column {
        id: list

        property Item current: null

        function mark(row) {
            if (current)
                current.highlighted = false
            current = row
            if (row)
                row.highlighted = true
        }
        function step(by) {
            var usable = []
            for (var i = 0; i < children.length; ++i)
                if (children[i] instanceof MenuRow && children[i].enabled)
                    usable.push(children[i])
            var at = usable.indexOf(current)
            if (usable.length)
                mark(usable[at < 0 ? (by > 0 ? 0 : usable.length - 1) : (at + by + usable.length) % usable.length])
        }

        focus: true
        Keys.onDownPressed: step(1)
        Keys.onUpPressed: step(-1)
        Keys.onReturnPressed: if (current) current.clicked()
        Keys.onEnterPressed: if (current) current.clicked()
        Keys.onSpacePressed: if (current) current.clicked()
        Keys.onEscapePressed: root.close()
    }
}
