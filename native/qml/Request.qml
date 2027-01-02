import QtQuick
import "js/Bio.js" as Bio

// One network request at a time. The service clients answer through signals
// that carry no request ID, so a page allows a single request, matches the
// answer by kind, and stops waiting when nothing arrives.
Item {
    id: root

    property var _pending: null
    readonly property bool busy: _pending !== null
    readonly property string label: _pending ? _pending.label : ""
    property real received: 0
    property string problem: ""
    property int patience: 45000

    visible: false

    // Runs `send`, then `done(payload)` once answer(kind, …) arrives.
    // `failed(message)` replaces the default of setting `problem`.
    function ask(label, kind, send, done, failed) {
        _pending = { label: label, kind: kind, done: done, failed: failed || null }
        received = 0
        problem = ""
        timer.restart()
        send()
    }

    function expects(kind) { return _pending !== null && _pending.kind === kind }

    function answer(kind, payload, error) {
        if (!expects(kind))
            return
        if (error) {
            fail(Bio.networkMessage(error))
            return
        }
        var done = _pending.done
        _pending = null
        timer.stop()
        done(payload)
    }

    function fail(message) {
        var failed = _pending ? _pending.failed : null
        _pending = null
        timer.stop()
        if (failed)
            failed(message)
        else
            problem = message
    }

    Timer {
        id: timer
        interval: root.patience
        onTriggered: root.fail("The service did not respond. Try again in a moment.")
    }
}
