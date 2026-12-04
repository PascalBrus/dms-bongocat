import QtQuick
import QtTest
import Quickshell.Io
import Quickshell.Hyprland
import qs.Services
import "../../dmsBongocat"

Item {
    id: stage

    Component {
        id: bridgeComponent
        KeyBridge {
            owner: "c1"
            property var keys: []
            onKeyEvent: (category, edge) => keys = keys.concat([category + "," + edge])
        }
    }

    TestCase {
        name: "KeyBridge"

        readonly property string hookPath: Qt.resolvedUrl("../../dmsBongocat/bongocat.lua").toString().replace("file://", "")
        readonly property string injectOpen: "hyprctl eval dofile([==[" + hookPath + "]==]); bongocat_start(\"c1\"); bongocat_set_gate(true)"
        readonly property string injectClosed: "hyprctl eval dofile([==[" + hookPath + "]==]); bongocat_start(\"c1\"); bongocat_set_gate(false)"
        readonly property string gateOpen: "hyprctl eval if bongocat_set_gate then bongocat_set_gate(true) end"
        readonly property string gateClosed: "hyprctl eval if bongocat_set_gate then bongocat_set_gate(false) end"
        readonly property string stop: "hyprctl eval if bongocat_stop then bongocat_stop(\"c1\") end"

        function init() {
            FakeCommands.reset();
            IdleService.isShellLocked = false;
            ToastService.errors = [];
        }

        function start() {
            const b = createTemporaryObject(bridgeComponent, stage);
            tryCompare(b, "busy", false);
            return b;
        }

        function test_startingWhileUnlockedInjectsWithTheGateOpen() {
            start();
            compare(FakeCommands.ran, [injectOpen]);
        }

        function test_startingWhileLockedInjectsWithTheGateClosed() {
            IdleService.isShellLocked = true;
            start();
            compare(FakeCommands.ran, [injectClosed]);
        }

        function test_lockingClosesTheGateAndUnlockingOpensIt() {
            const b = start();
            IdleService.isShellLocked = true;
            tryCompare(b, "busy", false);
            compare(FakeCommands.detached, [gateClosed]);
            IdleService.isShellLocked = false;
            tryCompare(b, "busy", false);
            compare(FakeCommands.ran, [injectOpen, gateOpen]);
        }

        function test_lockingClosesTheGateAtOnceWithoutWaitingForARunningInjection() {
            const b = createTemporaryObject(bridgeComponent, stage);
            verify(b.busy, "injection still running");
            IdleService.isShellLocked = true;
            compare(FakeCommands.detached, [gateClosed], "closed before the injection answers");
            compare(FakeCommands.ran, []);
        }

        function test_anInjectionThatOpenedTheGateIsClosedAgainIfLockedMeanwhile() {
            const b = createTemporaryObject(bridgeComponent, stage);
            IdleService.isShellLocked = true;
            tryCompare(b, "busy", false);
            compare(FakeCommands.ran, [injectOpen]);
            compare(FakeCommands.detached, [gateClosed, gateClosed], "closed again once the injection is in");
        }

        function test_configReloadInjectsAgain() {
            const b = start();
            Hyprland.rawEvent({ name: "configreloaded", data: "" });
            tryCompare(b, "busy", false);
            compare(FakeCommands.ran, [injectOpen, injectOpen]);
        }

        function test_keyEventsReachTheCat() {
            const b = start();
            Hyprland.rawEvent({ name: "custom", data: "bongocat,typing,press" });
            Hyprland.rawEvent({ name: "custom", data: "bongocat,modifier,release" });
            Hyprland.rawEvent({ name: "custom", data: "bongoprobe,test" });
            Hyprland.rawEvent({ name: "workspace", data: "8" });
            compare(b.keys, ["typing,press", "modifier,release"]);
        }

        function test_keyEventsAreDroppedWhileLocked() {
            const b = start();
            IdleService.isShellLocked = true;
            Hyprland.rawEvent({ name: "custom", data: "bongocat,typing,press" });
            compare(b.keys, []);
            IdleService.isShellLocked = false;
            Hyprland.rawEvent({ name: "custom", data: "bongocat,space,press" });
            compare(b.keys, ["space,press"]);
        }

        function test_failedInjectionShowsTheError() {
            FakeCommands.outputs = { [injectOpen]: "error: cannot open " + hookPath + ": No such file or directory\n" };
            FakeCommands.exitCodes = { [injectOpen]: 7 };
            start();
            compare(ToastService.errors, ["Bongo Cat: key hook failed to load: cannot open " + hookPath + ": No such file or directory"]);
        }

        function test_aHookPathHyprctlCannotTakeShowsTheErrorAndTheQueueGoesOn() {
            const b = createTemporaryObject(bridgeComponent, stage, { hookPath: "/odd]==]dir/bongocat.lua" });
            tryCompare(b, "busy", false);
            compare(ToastService.errors, ["Bongo Cat: key hook failed to load: unsupported hook path: /odd]==]dir/bongocat.lua"]);
            Hyprland.rawEvent({ name: "configreloaded", data: "" });
            IdleService.isShellLocked = true;
            IdleService.isShellLocked = false;
            tryCompare(b, "busy", false);
            compare(FakeCommands.ran, [gateOpen], "later calls still run");
        }

        function test_aHyprctlCallThatNeverAnswersShowsTheErrorAndTheQueueGoesOn() {
            FakeCommands.silent = [injectOpen];
            const b = createTemporaryObject(bridgeComponent, stage, { callTimeoutMs: 50 });
            Hyprland.rawEvent({ name: "configreloaded", data: "" });
            tryCompare(b, "busy", false, 1000);
            compare(ToastService.errors, ["Bongo Cat: key hook failed to load: hyprctl did not answer",
                                          "Bongo Cat: key hook failed to load: hyprctl did not answer"]);
            FakeCommands.silent = [];
            Hyprland.rawEvent({ name: "configreloaded", data: "" });
            tryCompare(b, "busy", false);
            compare(ToastService.errors.length, 2, "a working call shows nothing");
        }

        function test_workingInjectionShowsNoToast() {
            FakeCommands.outputs = { [injectOpen]: "ok\n" };
            start();
            compare(ToastService.errors, []);
        }

        function test_stoppingTheCatStopsTheHook() {
            const b = start();
            compare(FakeCommands.detached, []);
            b.destroy();
            tryCompare(FakeCommands, "detached", [stop]);
        }

        function test_quittingTheShellStopsTheHookOnce() {
            const b = start();
            Qt.application.aboutToQuit();
            compare(FakeCommands.detached, [stop], "stopped before teardown");
            b.destroy();
            wait(0);
            compare(FakeCommands.detached, [stop], "not stopped twice");
        }
    }
}
