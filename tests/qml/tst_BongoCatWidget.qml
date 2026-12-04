import QtQuick
import QtTest
import qs.Common
import Quickshell.Io
import Quickshell.Hyprland
import qs.Services
import "../../dmsBongocat"

Item {
    id: stage
    width: 400
    height: 300

    // A colour the cat never uses: wherever it shows through, the widget is transparent.
    Rectangle {
        anchors.fill: parent
        color: "#00ff00"
    }

    readonly property string monitorsJson: JSON.stringify([
        { name: "DP-1", width: 5120, height: 1440, reserved: [0, 66, 0, 0] }
    ])
    readonly property var screenDP1: ({ name: "DP-1", width: 5120, height: 1440 })

    Component {
        id: widgetComponent
        BongoCatWidget {}
    }

    TestCase {
        name: "BongoCatWidget"
        when: windowShown

        function init() {
            failOnWarning(/Binding loop/);
            FakeCommands.reset();
            FakeCommands.outputs = { "hyprctl -j monitors": stage.monitorsJson };
            SessionData.desktopWidgetInstancePositions = {};
            Theme.isLightMode = false;
            Theme.surfaceContainer = "#211f26";
        }

        // Loads the widget the way DMS does: create, then inject instance, size and screen.
        function loadWidget(opts) {
            const w = createTemporaryObject(widgetComponent, stage);
            w.pluginId = "dmsBongocat";
            w.instanceId = "inst1";
            w.instanceData = { config: opts?.config ?? {} };
            w.width = w.defaultWidth;
            w.height = w.defaultHeight;
            w.screen = stage.screenDP1;
            return w;
        }

        function test_defaultSizeMatchesTheArtAspect() {
            const w = loadWidget();
            compare(w.defaultWidth * 24, w.defaultHeight * 32);
        }

        function test_drawsTheRestPoseInMocha() {
            const w = loadWidget();
            const cat = findChild(w, "cat");
            verify(cat, "widget holds a CatCanvas");
            compare(cat.layers, ["body", "face_open", "pawL_up", "pawR_up"]);
            compare(cat.colours.outline, "#11111b");
            compare(cat.colours.fill, "#cdd6f4");
            compare(cat.colours.accent, "#f5c2e7");
            compare(cat.colours.desk, "#45475a");
        }

        function coloursOf(w) {
            const c = findChild(w, "cat").colours;
            return [c.outline, c.fill, c.accent, c.desk].map(String);
        }

        function test_materialLightPresetRecoloursTheCat() {
            const w = loadWidget({ config: { catColours: "materialLight" } });
            compare(coloursOf(w), ["#1d1b20", "#fef7ff", "#6750a4", "#e8def8"]);
        }

        function test_changingThePresetRecoloursTheCatLive() {
            const w = loadWidget({ config: { catColours: "mocha" } });
            w.instanceData = { config: { catColours: "materialLight" } };
            tryCompare(findChild(w, "cat").colours, "fill", "#fef7ff");
        }

        function test_customDrawsTheStoredColours() {
            const w = loadWidget({ config: {
                catColours: "custom", catOutline: "#010203", catFill: "#040506", catAccent: "#070809", catDesk: "#0a0b0c"
            } });
            compare(coloursOf(w), ["#010203", "#040506", "#070809", "#0a0b0c"]);
        }

        function test_autoFollowsDmsDarkAndLightModeLive() {
            const w = loadWidget({ config: { catColours: "auto" } });
            compare(coloursOf(w), ["#11111b", "#cdd6f4", "#f5c2e7", "#45475a"]);
            Theme.isLightMode = true;
            tryCompare(findChild(w, "cat").colours, "fill", "#fef7ff");
            compare(coloursOf(w), ["#1d1b20", "#fef7ff", "#6750a4", "#e8def8"]);
            Theme.isLightMode = false;
            tryCompare(findChild(w, "cat").colours, "fill", "#cdd6f4");
        }

        function test_noBackgroundAroundTheCat() {
            const w = loadWidget();
            waitForRendering(w);
            const img = grabImage(w);
            compare(String(img.pixel(1, 1)), "#00ff00", "top-left corner shows what is beneath");
            compare(String(img.pixel(w.width - 2, 1)), "#00ff00", "top-right corner shows what is beneath");
        }

        function test_backgroundIsOffByDefault() {
            const w = loadWidget();
            verify(!findChild(w, "background").visible);
        }

        function test_backgroundSwitchedOnIsARoundedCardBehindTheCat() {
            const w = loadWidget({ config: { background: true, backgroundColour: "mochaBase" } });
            waitForRendering(w);
            const img = grabImage(w);
            compare(String(img.pixel(0, 0)), "#00ff00", "rounded corner shows what is beneath");
            compare(String(img.pixel(Theme.cornerRadius + 2, 1)), "#1e1e2e", "card along the top edge");
            compare(findChild(w, "background").radius, Theme.cornerRadius);
        }

        function test_backgroundScalesWithTheWidget() {
            const w = loadWidget({ config: { background: true } });
            w.width = 320;
            w.height = 240;
            const card = findChild(w, "background");
            compare([card.width, card.height], [320, 240]);
        }

        function test_backgroundPresetsUseTheTableColours() {
            const w = loadWidget({ config: { background: true, backgroundColour: "materialLight" } });
            const card = findChild(w, "background");
            compare(String(card.color), "#f3f0f4");
            w.instanceData = { config: { background: true, backgroundColour: "custom", backgroundCustom: "#123456" } };
            compare(String(card.color), "#123456");
        }

        function test_adaptiveBackgroundFollowsTheDmsThemeLive() {
            const w = loadWidget({ config: { background: true } });
            const card = findChild(w, "background");
            compare(String(card.color), "#211f26");
            Theme.surfaceContainer = "#f3edf7";
            compare(String(card.color), "#f3edf7");
        }

        function test_newWidgetMovesToTopRightBelowTheBar() {
            SessionData.desktopWidgetInstancePositions = {
                inst1: { "DP-1": { x: 0, y: 0, anchorX: "center", anchorY: "center", width: 192, height: 144 } }
            };
            loadWidget();
            tryVerify(() => SessionData.desktopWidgetInstancePositions.inst1["DP-1"].bongoCatPlaced === true);
            const pos = SessionData.desktopWidgetInstancePositions.inst1["DP-1"];
            compare(pos.anchorX, "end");
            compare(pos.x, 12, "one DMS spacing from the right edge");
            compare(pos.y, 66 + 12, "one DMS spacing below the bar");
            compare(pos.anchorY, undefined);
            compare(pos.width, 192, "size kept");
        }

        function test_placedWidgetStaysWhereTheUserMovedIt() {
            const moved = { x: 300, y: 700, bongoCatPlaced: true };
            SessionData.desktopWidgetInstancePositions = { inst1: { "DP-1": moved } };
            loadWidget();
            wait(50);
            compare(SessionData.desktopWidgetInstancePositions.inst1["DP-1"], moved);
        }

        function key(category, edge) {
            Hyprland.rawEvent({ name: "custom", data: "bongocat," + category + "," + (edge ?? "press") });
        }

        function pawsOf(cat) {
            return [cat.layers[cat.layers.length - 2], cat.layers[cat.layers.length - 1]];
        }

        function test_typingTapsAlternatingPawsThatLiftAfter100ms() {
            const w = loadWidget();
            const cat = findChild(w, "cat");
            key("typing");
            compare(pawsOf(cat), ["pawL_down", "pawR_up"]);
            tryVerify(() => pawsOf(cat)[0] === "pawL_up", 300, "paw lifts");
            key("erase");
            compare(pawsOf(cat), ["pawL_up", "pawR_down"]);
            tryVerify(() => pawsOf(cat)[1] === "pawR_up", 300, "paw lifts");
        }

        function test_aTapLastsAbout100msByDefault() {
            const w = loadWidget();
            const cat = findChild(w, "cat");
            key("typing");
            wait(60);
            compare(pawsOf(cat)[0], "pawL_down", "still down at 60 ms");
            tryVerify(() => pawsOf(cat)[0] === "pawL_up", 200);
        }

        function test_spaceSlamsBothPaws() {
            const w = loadWidget();
            const cat = findChild(w, "cat");
            key("space");
            compare(pawsOf(cat), ["pawL_down", "pawR_down"]);
            tryVerify(() => pawsOf(cat)[0] === "pawL_up" && pawsOf(cat)[1] === "pawR_up", 300);
        }

        function test_aModifierHoldsAPawUntilItsRelease() {
            const w = loadWidget();
            const cat = findChild(w, "cat");
            key("modifier");
            compare(pawsOf(cat), ["pawL_down", "pawR_up"]);
            key("enter");
            compare(pawsOf(cat), ["pawL_down", "pawR_down"], "the free paw Slams");
            wait(250);
            compare(pawsOf(cat), ["pawL_down", "pawR_up"], "held paw stays down");
            key("modifier", "release");
            compare(pawsOf(cat), ["pawL_up", "pawR_up"]);
        }

        function test_theTapTimerSettingChangesTapsLive() {
            const w = loadWidget();
            const cat = findChild(w, "cat");
            w.instanceData = { config: { tapTimer: 300 } };
            key("typing");
            wait(200);
            compare(pawsOf(cat)[0], "pawL_down", "still down at 200 ms with a 300 ms timer");
            tryVerify(() => pawsOf(cat)[0] === "pawL_up", 300);
        }

        function test_eraseTapsAndPullsTheNopeFaceFor400ms() {
            const w = loadWidget();
            const cat = findChild(w, "cat");
            Hyprland.rawEvent({ name: "custom", data: "bongocat,erase,press" });
            compare(cat.layers, ["body", "face_nope", "pawL_down", "pawR_up"]);
            tryCompare(cat, "layers", ["body", "face_nope", "pawL_up", "pawR_up"], 300, "paw lifts, face stays");
            wait(150);
            compare(cat.layers[1], "face_nope", "still Nope at ~250 ms");
            tryCompare(cat, "layers", ["body", "face_open", "pawL_up", "pawR_up"], 400, "face ends");
        }

        function test_repeatedErasesKeepTheNopeFaceUp() {
            const w = loadWidget({ config: { nopeMs: 200 } });
            const cat = findChild(w, "cat");
            for (let i = 0; i < 4; i++) {
                Hyprland.rawEvent({ name: "custom", data: "bongocat,erase,press" });
                wait(120);
                compare(cat.layers[1], "face_nope", "still Nope after Erase " + (i + 1));
            }
            tryCompare(cat, "layers", ["body", "face_open", "pawL_up", "pawR_up"], 300);
        }

        function test_otherKeysDoNotPullTheNopeFace() {
            const w = loadWidget();
            const cat = findChild(w, "cat");
            Hyprland.rawEvent({ name: "custom", data: "bongocat,typing,press" });
            compare(cat.layers[1], "face_open");
        }

        function test_theNopeFaceSettingChangesTheDurationLive() {
            const w = loadWidget({ config: { nopeMs: 2000 } });
            const cat = findChild(w, "cat");
            w.instanceData = { config: { nopeMs: 100 } };
            Hyprland.rawEvent({ name: "custom", data: "bongocat,erase,press" });
            compare(cat.layers[1], "face_nope");
            tryVerify(() => cat.layers[1] === "face_open", 300, "ends after the new 100 ms");
        }

        function test_releasesDoNotTap() {
            const w = loadWidget();
            const cat = findChild(w, "cat");
            key("modifier", "release");
            compare(cat.layers, ["body", "face_open", "pawL_up", "pawR_up"]);
        }

        function test_noTapWhileLocked() {
            IdleService.isShellLocked = true;
            const w = loadWidget();
            const cat = findChild(w, "cat");
            Hyprland.rawEvent({ name: "custom", data: "bongocat,typing,press" });
            compare(cat.layers, ["body", "face_open", "pawL_up", "pawR_up"]);
            IdleService.isShellLocked = false;
        }

        // Sub-second stage times keep this fast; the slider limits are SleepModel's job.
        function test_catTurnsDrowsyThenAsleepAndAnyKeyWakesIt() {
            const w = loadWidget({ config: { drowsyAfter: 0.2, asleepAfter: 0.4 } });
            const cat = findChild(w, "cat");
            tryVerify(() => cat.layers[1] === "face_drowsy", 1000, "Drowsy");
            verify(cat.layers.indexOf("zzz") === -1, "no z bubble while Drowsy");
            tryVerify(() => cat.layers[1] === "face_asleep", 1000, "Asleep");
            compare(cat.layers[cat.layers.length - 1], "zzz", "z bubble on top");
            Hyprland.rawEvent({ name: "custom", data: "bongocat,modifier,press" });
            compare(cat.layers, ["body", "face_open", "pawL_down", "pawR_up"], "a Modifier wakes it into the paw pose");
            tryVerify(() => cat.layers[1] === "face_drowsy", 1000, "dozes off again");
        }

        function test_changingTheSleepTimesAppliesLive() {
            const w = loadWidget({ config: { drowsyAfter: 60, asleepAfter: 120 } });
            const cat = findChild(w, "cat");
            wait(100);
            compare(cat.layers[1], "face_open");
            w.instanceData = { config: { drowsyAfter: 0.05, asleepAfter: 0.1 } };
            tryVerify(() => cat.layers[1] === "face_asleep", 1000);
        }

        function test_syncedPositionIsStoredAsScreenFractions() {
            loadWidget({ config: { syncPositionAcrossScreens: true } });
            tryVerify(() => SessionData.desktopWidgetInstancePositions.inst1?._synced?.bongoCatPlaced === true);
            compare(SessionData.desktopWidgetInstancePositions.inst1._synced.y, 78 / 1440);
        }
    }
}
