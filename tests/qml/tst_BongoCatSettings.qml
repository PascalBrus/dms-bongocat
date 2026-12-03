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
    }
}
