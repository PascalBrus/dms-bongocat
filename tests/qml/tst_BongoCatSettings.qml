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

        function test_pageShowsOnlyTheOverlayHelpText() {
            const page = createTemporaryObject(settingsComponent, parent);
            compare(page.pluginId, "dmsBongocat");
            compare(page.children.length, 1);
            compare(page.children[0].text,
                    "Turn on <i>Show on overlay</i> and <i>Click through</i> in this widget's DMS settings.");
        }
    }
}
