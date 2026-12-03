import QtQuick
import Quickshell.Io
import qs.Common
import qs.Modules.Plugins
import "CatLook.js" as CatLook
import "ColourChoice.js" as ColourChoice
import "PawModel.js" as PawModel
import "Placement.js" as Placement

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

    CatCanvas {
        objectName: "cat"
        anchors.fill: parent
        layers: ["body", "face_open"].concat(PawModel.layers(root.paws, root.now))
        colours: ColourChoice.resolve(CatLook.catColourChoice, root.pluginData?.catColours,
                                      root.pluginData, { isLightMode: Theme.isLightMode })
    }

    // ---- Paws: PawModel decides, a timer wakes us when a Tap lifts ----

    property var paws: PawModel.rest()
    property real now: 0

    KeyBridge {
        onKeyEvent: (category, edge) => root.pawKey(category, edge, Date.now())
    }

    function pawKey(category, edge, t) {
        paws = edge === "press"
            ? PawModel.press(paws, category, t, PawModel.tapMs(pluginData?.tapTimer))
            : PawModel.release(paws, category, t);
        now = t;
        scheduleLift();
    }

    function scheduleLift() {
        const due = PawModel.nextDeadline(paws, now);
        if (due === null) {
            lift.stop();
            return;
        }
        lift.interval = Math.max(1, due - now);
        lift.restart();
    }

    Timer {
        id: lift
        onTriggered: {
            root.now = Date.now();
            root.scheduleLift();
        }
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
