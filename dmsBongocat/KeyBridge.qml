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
    readonly property bool busy: pending.length > 0 || current !== null

    property string hookPath: KeyEvents.localPath(Qt.resolvedUrl("bongocat.lua"))
    // This cat's id in the hook. One cat runs per screen; the hook keeps running until
    // the last of them stops.
    property string owner: KeyEvents.newOwner()
    // A hyprctl call that hasn't answered by then counts as failed, so the queue goes on.
    property int callTimeoutMs: 5000

    // hyprctl calls run one at a time, in order, so opening the gate can never overtake an
    // injection. The gate value is read when a call starts, so it is always current.
    // Closing the gate on lock skips the queue (closeGateNow).
    property var pending: []
    // The running call (a Process from `callComponent`), or null.
    property var current: null

    function enqueue(kind) {
        pending = pending.concat([kind]);
        runNext();
    }

    function runNext() {
        if (current !== null || pending.length === 0)
            return;
        const kind = pending[0];
        pending = pending.slice(1);
        let code;
        try {
            code = kind === "inject" ? KeyEvents.injectCode(hookPath, owner, !locked) : KeyEvents.gateCode(!locked);
        } catch (e) {
            report(kind, KeyEvents.failureText(e.message));
            Qt.callLater(runNext);
            return;
        }
        current = callComponent.createObject(bridge, { kind: kind, opensGate: !locked, command: ["hyprctl", "eval", code] });
        timeout.restart();
        current.running = true;
    }

    // Called by a call once both its exit code and all of stdout are in (in either order).
    function finished(call) {
        if (call !== current || call.exitCode === null || call.output === null)
            return;
        report(call.kind, KeyEvents.failureMessage(call.output, call.exitCode));
        endCall();
    }

    // Gives up on a call that never answered (hyprctl hung or never started).
    function timedOut() {
        if (current === null)
            return;
        report(current.kind, KeyEvents.failureText("hyprctl did not answer"));
        endCall();
    }

    function endCall() {
        const call = current;
        current = null;
        timeout.stop();
        // Locked while this call opened the gate: close it again.
        if (call.opensGate && locked)
            closeGateNow();
        call.destroy();
        Qt.callLater(runNext);
    }

    // Failed injections show a toast; gate calls fail quietly.
    function report(kind, message) {
        if (kind === "inject" && message)
            ToastService.showError(message, "", "", "dmsBongocat");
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
    // Stops the hook, once. A child Process dies with us, so this uses a detached one.
    property bool stopped: false
    function stopHook() {
        if (stopped)
            return;
        stopped = true;
        Quickshell.execDetached(["hyprctl", "eval", KeyEvents.stopCode(owner)]);
    }
    Component.onDestruction: stopHook()
    // Quickshell has no quit signal of its own; on a clean shell quit, stop the hook before
    // teardown rather than relying on destruction alone. A crash or SIGKILL runs neither
    // (accepted risk, ADR 0001).
    property Connections quit: Connections {
        target: Qt.application
        function onAboutToQuit() {
            bridge.stopHook();
        }
    }

    property Timer timeout: Timer {
        interval: bridge.callTimeoutMs
        onTriggered: bridge.timedOut()
    }

    // One Process per call, so a late answer from an abandoned call can't be taken for
    // the next one's.
    property Component callComponent: Component {
        Process {
            id: call
            property string kind: ""
            property bool opensGate: false
            property var exitCode: null
            property var output: null
            stdout: StdioCollector {
                onStreamFinished: {
                    call.output = text;
                    bridge.finished(call);
                }
            }
            onExited: (code, status) => {
                exitCode = code;
                bridge.finished(call);
            }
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
