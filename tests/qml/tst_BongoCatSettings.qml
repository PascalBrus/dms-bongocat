import QtQuick
import QtTest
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
