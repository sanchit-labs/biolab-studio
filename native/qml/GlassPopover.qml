import QtQuick
import QtQuick.Controls.Basic

// Transient glass surface for dropdowns and menus. The blurred backdrop is
// sampled when it opens and then held, so nothing is re-blurred per frame.
Popup {
    id: root

    padding: 6
    margins: 8
    modal: false
    closePolicy: Popup.CloseOnEscape | Popup.CloseOnPressOutsideParent

    background: GlassSurface {
        id: surface
        raised: true
        // Over a dialog the page behind is the wrong thing to sample.
        backdrop: Workspace.openDialogs > 0 ? null : Workspace.backdrop
        liveBackdrop: false
    }
    onOpened: surface.refreshBackdrop()

    // A dialog opened from the keyboard replaces an open menu.
    readonly property Connections dialogs: Connections {
        target: Workspace
        function onOpenDialogsChanged() { if (Workspace.openDialogs > 0) root.close() }
    }

    enter: Transition {
        NumberAnimation { property: "opacity"; from: 0; to: 1; duration: Theme.animationFast; easing.type: Theme.easingStandard }
    }
    exit: Transition {
        NumberAnimation { property: "opacity"; from: 1; to: 0; duration: Theme.animationFast; easing.type: Theme.easingStandard }
    }
}
