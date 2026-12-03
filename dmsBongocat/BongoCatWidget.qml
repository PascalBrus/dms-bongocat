import QtQuick
import Quickshell.Io
import qs.Common
import qs.Modules.Plugins
import "Background.js" as Background
import "CatLook.js" as CatLook
import "ColourChoice.js" as ColourChoice
import "KeyEvents.js" as KeyEvents
import "NopeFace.js" as NopeFace
import "PawModel.js" as PawModel
import "Placement.js" as Placement
import "Setting.js" as Setting
import "SleepModel.js" as SleepModel

// The Bongo Cat desktop widget. Wiring only: what to draw lives in CatCanvas and CatLook.
DesktopPluginComponent {
    id: root

    // Injected by DMS when declared (DesktopWidgetContent.qml).
    property var screen: null

    // 32x24 art grid, 6 px per cell. DMS saves the first size from these.
    property real defaultWidth: 192
    property real defaultHeight: 144
    minWidth: 64
    minHeight: 48

    // The Background card: DMS's desktop-widget frame is transparent, so we draw it.
    Rectangle {
        objectName: "background"
        anchors.fill: parent
        visible: root.pluginData?.background ?? false
        radius: Theme.cornerRadius
        color: ColourChoice.resolve(Background.backgroundColourChoice, root.pluginData?.backgroundColour,
                                    root.pluginData, { surfaceContainer: Theme.surfaceContainer }).background
    }

    CatCanvas {
        objectName: "cat"
        anchors.fill: parent
        // Nope goes on last: it overrides the sleep faces while active.
        layers: NopeFace.dress(SleepModel.dress(["body", "face_open"].concat(PawModel.layers(root.paws, root.now)),
                                                root.sleep, root.now, root.sleepTiming),
                               root.nope, root.now)
        colours: ColourChoice.resolve(CatLook.catColourChoice, root.pluginData?.catColours,
                                      root.pluginData, { isLightMode: Theme.isLightMode })
    }

    // ---- Keys: PawModel moves the paws, Erase also pulls the Nope face ----

    property var paws: PawModel.rest()
    property var nope: NopeFace.none()
    property real now: 0

    KeyBridge {
        onKeyEvent: (category, edge) => {
            if (edge === "press")
                root.wake();
            root.react(category, edge, Date.now());
        }
    }

    // A slider setting's value (Setting.js) from pluginData.
    function setting(s) {
        return Setting.value(s, pluginData?.[s.key]);
    }

    function react(category, edge, t) {
        if (edge === "press" && category === KeyEvents.categories.erase)
            nope = NopeFace.erase(nope, t, setting(NopeFace.duration));
        paws = edge === "press"
            ? PawModel.press(paws, category, t, setting(PawModel.tapTimer))
            : PawModel.release(paws, category, t);
        now = t;
        scheduleDeadline();
    }

    // The Tap's deadline and the Nope face's share one timer.
    function scheduleDeadline() {
        const due = [PawModel.nextDeadline(paws, now), NopeFace.nextDeadline(nope, now)].filter(d => d !== null);
        runAt(deadlineTimer, due.length ? Math.min(...due) : null);
    }

    // Fires `timer` once at time `due` (ms, like `now`), or stops it for null.
    function runAt(timer, due) {
        if (due === null) {
            timer.stop();
            return;
        }
        timer.interval = Math.max(1, due - now);
        timer.restart();
    }

    Timer {
        id: deadlineTimer
        onTriggered: {
            root.now = Date.now();
            root.scheduleDeadline();
        }
    }

    // ---- Sleep: Idle blinks, Drowsy, Asleep; any press wakes (SleepModel.js) ----

    property var sleep: SleepModel.awake(Date.now(), Math.random())
    readonly property var sleepTiming: SleepModel.timing(pluginData)
    // Later, not now: tickSleep writes `now`, which the layers binding reading sleepTiming
    // depends on (a binding loop).
    onSleepTimingChanged: Qt.callLater(tickSleep)
    Component.onCompleted: tickSleep()

    function wake() {
        sleep = SleepModel.pressed(sleep, Date.now(), Math.random());
        tickSleep();
    }

    function tickSleep() {
        now = Date.now();
        sleep = SleepModel.advance(sleep, now, Math.random());
        runAt(doze, SleepModel.nextDeadline(sleep, now, sleepTiming));
    }

    Timer {
        id: doze
        onTriggered: root.tickSleep()
    }

    // ---- Default spot: top right, below the bar (once per instance) ----

    readonly property bool syncPosition: instanceData?.config?.syncPositionAcrossScreens ?? false
    readonly property string positionKey: syncPosition ? "_synced" : SettingsData.getScreenDisplayName(screen)

    // DMS saves the centred default position right after loading us and binds `screen`
    // last, so wait for both before asking Hyprland where the bar ends.
    onScreenChanged: Qt.callLater(startPlacement)
    onInstanceIdChanged: Qt.callLater(startPlacement)

    function startPlacement() {
        if (!screen || !instanceId || monitors.running)
            return;
        if (storedPosition()?.bongoCatPlaced)
            return;
        monitors.running = true;
    }

    // What DMS has saved for this instance on this screen (or synced), if anything.
    function storedPosition() {
        return SessionData.desktopWidgetInstancePositions[instanceId]?.[positionKey];
    }

    function place(monitorsJson) {
        const spot = Placement.defaultSpot(storedPosition(), {
            reservedTop: Placement.reservedTop(monitorsJson, screen.name),
            gap: Theme.spacingM,
            synced: syncPosition,
            screenWidth: screen.width,
            screenHeight: screen.height
        });
        if (spot)
            SessionData.updateDesktopWidgetInstancePosition(instanceId, positionKey, spot);
    }

    Process {
        id: monitors
        command: ["hyprctl", "-j", "monitors"]
        stdout: StdioCollector {
            onStreamFinished: root.place(text)
        }
    }
}
