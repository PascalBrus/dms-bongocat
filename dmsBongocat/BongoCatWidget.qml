import QtQuick
import Quickshell.Io
import qs.Common
import qs.Modules.Plugins
import "Background.js" as Background
import "CatLook.js" as CatLook
import "ColourChoice.js" as ColourChoice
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

    function react(category, edge, t) {
        if (edge === "press" && category === "erase")
            nope = NopeFace.erase(nope, t, Setting.value(NopeFace.duration, pluginData?.[NopeFace.duration.key]));
        paws = edge === "press"
            ? PawModel.press(paws, category, t, Setting.value(PawModel.tapTimer, pluginData?.[PawModel.tapTimer.key]))
            : PawModel.release(paws, category, t);
        now = t;
        scheduleLift();
    }

    function scheduleLift() {
        // The Tap's deadline and the Nope face's share one timer.
        const due = [PawModel.nextDeadline(paws, now), NopeFace.nextDeadline(nope, now)]
            .filter(d => d !== null).reduce((a, b) => Math.min(a, b), Infinity);
        if (due === Infinity) {
            deadlineTimer.stop();
            return;
        }
        deadlineTimer.interval = Math.max(1, due - now);
        deadlineTimer.restart();
    }

    Timer {
        id: deadlineTimer
        onTriggered: {
            root.now = Date.now();
            root.scheduleLift();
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
        const due = SleepModel.nextDeadline(sleep, now, sleepTiming);
        if (due === null) {
            doze.stop();
            return;
        }
        doze.interval = Math.max(1, due - now);
        doze.restart();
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
        if (SessionData.desktopWidgetInstancePositions[instanceId]?.[positionKey]?.bongoCatPlaced)
            return;
        monitors.running = true;
    }

    function place(monitorsJson) {
        const stored = SessionData.desktopWidgetInstancePositions[instanceId]?.[positionKey];
        const spot = Placement.defaultSpot(stored, {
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
