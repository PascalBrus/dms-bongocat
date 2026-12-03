import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import qs.Services
import "KeyEvents.js" as KeyEvents

// The key path from compositor to cat. While this object lives, the Hyprland hook
// (bongocat.lua) is injected, re-injected after every config reload, and its gate is open
// exactly while DMS is unlocked. Emits keyEvent for each key category event; never sees,
// logs or stores which key was pressed.
QtObject {
    id: bridge

    // category: space|enter|erase|typing|modifier; edge: press|release (release: Modifiers only).
    signal keyEvent(string category, string edge)

    readonly property bool locked: IdleService.isShellLocked
    // True while hyprctl calls are pending.
    readonly property bool busy: pending.length > 0 || hyprctl.running

    readonly property string hookPath: KeyEvents.localPath(Qt.resolvedUrl("bongocat.lua"))

    // hyprctl calls run one at a time, in order, so opening the gate can never overtake an
    // injection. The gate value is read when a call starts, so it is always current.
    // Closing the gate on lock skips the queue (closeGateNow).
    property var pending: []

    function enqueue(kind) {
        pending = pending.concat([kind]);
        runNext();
    }

    function runNext() {
        if (hyprctl.running || pending.length === 0)
            return;
        const kind = pending[0];
        pending = pending.slice(1);
        hyprctl.kind = kind;
        hyprctl.opensGate = !locked;
        hyprctl.exitCode = null;
        hyprctl.output = null;
        hyprctl.command = ["hyprctl", "eval",
                           kind === "inject" ? KeyEvents.injectCode(hookPath, !locked) : KeyEvents.gateCode(!locked)];
        hyprctl.running = true;
    }

    // Called once both the exit code and all of stdout are in (in either order).
    function finished() {
        if (hyprctl.exitCode === null || hyprctl.output === null)
            return;
        if (hyprctl.kind === "inject") {
            const message = KeyEvents.failureMessage(hyprctl.output, hyprctl.exitCode);
            if (message)
                ToastService.showError(message, "", "", "dmsBongocat");
        }
        // Locked while this call opened the gate: close it again.
        if (hyprctl.opensGate && locked)
            closeGateNow();
        hyprctl.exitCode = null;
        Qt.callLater(runNext);
    }

    // Turns the gate off right away, alongside whatever call is running.
    function closeGateNow() {
        Quickshell.execDetached(["hyprctl", "eval", KeyEvents.gateCode(false)]);
    }

    property bool started: false

    onLockedChanged: {
        if (!started)
            return;
        if (locked)
            closeGateNow();
        else
            enqueue("gate");
    }
    Component.onCompleted: {
        started = true;
        enqueue("inject");
    }
    // A child Process dies with us, so stop the hook from a detached one.
    Component.onDestruction: Quickshell.execDetached(["hyprctl", "eval", KeyEvents.stopCode()])

    property Process hyprctl: Process {
        property string kind: ""
        property bool opensGate: false
        property var exitCode: null
        property var output: null
        stdout: StdioCollector {
            onStreamFinished: {
                bridge.hyprctl.output = text;
                bridge.finished();
            }
        }
        onExited: (code, status) => {
            exitCode = code;
            bridge.finished();
        }
    }

    property Connections events: Connections {
        target: Hyprland
        function onRawEvent(event) {
            const e = KeyEvents.parse(event.name, event.data, bridge.locked);
            if (!e)
                return;
            if (e.kind === "reload")
                bridge.enqueue("inject");
            else
                bridge.keyEvent(e.category, e.edge);
        }
    }
}
