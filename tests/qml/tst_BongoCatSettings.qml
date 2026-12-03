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
        id: serviceComponent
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
            const service = createTemporaryObject(serviceComponent, parent);
            const page = createTemporaryObject(settingsComponent, parent);
            page.pluginService = service;
            const slider = findChild(page, "tapTimer");
            slider.value = 137;
            compare(slider.value, 140);
            tryCompare(service.store, "tapTimer", 140);
        }
    }
}
