import QtQuick
import QtTest
import qs.Common
import "../../dmsBongocat"

Item {
    width: 400
    height: 300

    Component {
        id: settingsComponent
        BongoCatSettings {}
    }

    Component {
        id: fakeServiceComponent
        FakePluginService {}
    }

    TestCase {
        name: "BongoCatSettings"

        function test_pageStartsWithTheOverlayHelpText() {
            const page = createTemporaryObject(settingsComponent, parent);
            compare(page.pluginId, "dmsBongocat");
            compare(page.children[0].text,
                    "Turn on <i>Show on overlay</i> and <i>Click through</i> in this widget's DMS settings.");
        }

        function test_pageHasTheNopeFaceSlider() {
            const page = createTemporaryObject(settingsComponent, parent);
            const s = findChild(page, "nopeFace");
            verify(s, "Nope face slider on the page");
            compare(s.settingKey, "nopeMs");
            compare(s.label, "Nope face (default 400 ms)");
            compare(s.minimum, 100);
            compare(s.maximum, 2000);
            compare(s.defaultValue, 400);
            compare(s.value, 400);
            compare(s.unit, "ms");
        }

        function test_theNopeFaceSliderSavesIn50msSteps() {
            const service = createTemporaryObject(fakeServiceComponent, parent);
            const page = createTemporaryObject(settingsComponent, parent, { pluginService: service });
            const s = findChild(page, "nopeFace");
            s.value = 772;
            compare(s.value, 750);
            compare(service.store.nopeMs, 750);
            s.value = 1776;
            compare(service.store.nopeMs, 1800);
        }

        function test_pageHasTheCatColoursChoice() {
            const page = createTemporaryObject(settingsComponent, parent);
            const cat = findChild(page, "catColours");
            verify(cat, "Cat colours control on the page");
            compare(cat.label, "Cat colours");
            compare(cat.spec.key, "catColours");
            compare(cat.spec.roles.map(r => r.key), ["catOutline", "catFill", "catAccent", "catDesk"]);
        }

        function test_pageHasTheTapTimerSlider() {
            const page = createTemporaryObject(settingsComponent, parent);
            const slider = findChild(page, "tapTimer");
            verify(slider, "Tap timer slider on the page");
            compare(slider.settingKey, "tapTimer");
            compare(slider.label, "Tap timer (default 100 ms)");
            compare(slider.minimum, 50);
            compare(slider.maximum, 300);
            compare(slider.defaultValue, 100);
            compare(slider.value, 100);
            compare(slider.unit, "ms");
        }

        function test_theTapTimerMovesIn10msSteps() {
            const service = createTemporaryObject(fakeServiceComponent, parent);
            const page = createTemporaryObject(settingsComponent, parent);
            page.pluginService = service;
            const slider = findChild(page, "tapTimer");
            slider.value = 137;
            compare(slider.value, 140);
            tryCompare(service.store, "tapTimer", 140);
        }

        // ---- Background ----

        property var service

        function init() {
            Theme.surfaceContainer = "#211f26";
        }

        // Opens the page the way DMS does: create it, then hand it the pluginService.
        function openPage(stored) {
            service = createTemporaryObject(fakeServiceComponent, parent, { store: stored || {} });
            const page = createTemporaryObject(settingsComponent, parent);
            page.pluginService = service;
            tryVerify(() => backgroundPicker(page).isInitialized, 1000, "picker loaded");
            wait(0); // let pending pluginDataChanged reloads run
            return page;
        }

        function backgroundChoice(page) { return findChild(page, "backgroundColour"); }
        function backgroundDropdown(page) { return findChild(backgroundChoice(page), "choice"); }
        function backgroundPicker(page) { return findChild(backgroundChoice(page), "picker_background"); }

        function test_backgroundSwitchIsOffByDefaultAndSaves() {
            const page = openPage();
            const toggle = findChild(page, "background");
            compare(toggle.label, "Background");
            compare(toggle.value, false);
            toggle.value = true;
            compare(service.store.background, true);
        }

        function test_backgroundSectionComesAfterTheCatColours() {
            const page = openPage();
            const kids = Array.from(page.children);
            verify(kids.indexOf(findChild(page, "catColours")) < kids.indexOf(findChild(page, "background")));
            verify(kids.indexOf(findChild(page, "background")) < kids.indexOf(backgroundChoice(page)));
        }

        function test_backgroundColourIsAdaptiveWithTheThemeInADisabledPicker() {
            const page = openPage();
            compare(backgroundDropdown(page).label, "Background colour");
            compare(backgroundDropdown(page).value, "adaptive");
            compare(backgroundPicker(page).value.toString(), "#211f26");
            verify(!backgroundPicker(page).enabled, "disabled under Adaptive");
            Theme.surfaceContainer = "#f3edf7";
            compare(backgroundPicker(page).value.toString(), "#f3edf7", "follows the theme live");
        }

        function test_pickingABackgroundPresetFillsThePickerAndEditingSwitchesToCustom() {
            const page = openPage();
            backgroundDropdown(page).value = "mochaBase";
            verify(backgroundPicker(page).enabled);
            compare(backgroundPicker(page).value.toString(), "#1e1e2e");
            wait(0);
            compare(backgroundDropdown(page).value, "mochaBase");
            backgroundPicker(page).value = "#123456";
            compare(backgroundDropdown(page).value, "custom");
            compare(service.store.backgroundColour, "custom");
            compare(service.store.backgroundCustom, "#123456");
        }

        function test_pageHasTheSleepSlidersWithDefaultsInTheLabels() {
            const page = createTemporaryObject(settingsComponent, parent);
            const drowsy = findChild(page, "drowsyAfter");
            const asleep = findChild(page, "asleepAfter");
            verify(drowsy && asleep, "both sleep sliders on the page");
            compare([drowsy.settingKey, drowsy.label, drowsy.minimum, drowsy.maximum, drowsy.defaultValue, drowsy.unit],
                    ["drowsyAfter", "Drowsy after (default 15 s)", 5, 120, 15, "s"]);
            compare([asleep.settingKey, asleep.label, asleep.minimum, asleep.maximum, asleep.defaultValue, asleep.unit],
                    ["asleepAfter", "Asleep after (default 60 s)", 30, 600, 60, "s"]);
        }

        function test_asleepCanNeverBeSetAtOrBelowDrowsy() {
            const store = createTemporaryObject(fakeServiceComponent, parent);
            const page = createTemporaryObject(settingsComponent, parent, { pluginService: store });
            const drowsy = findChild(page, "drowsyAfter");
            const asleep = findChild(page, "asleepAfter");
            drowsy.value = 45;
            compare(asleep.minimum, 46, "minimum tracks Drowsy");
            compare(asleep.value, 60, "a valid Asleep value is kept");
            drowsy.value = 100;
            compare(asleep.minimum, 101);
            compare(asleep.value, 101, "Asleep is pushed above Drowsy");
            compare(store.loadPluginData("dmsBongocat", "asleepAfter", 0), 101, "and saved");
            drowsy.value = 10;
            compare(asleep.minimum, 30, "never below its own 30 s floor");
        }
    }
}
