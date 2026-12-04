import QtQuick
import QtTest
import qs.Common
import qs.Modules.Plugins
import "../../dmsBongocat"
import "../../dmsBongocat/CatLook.js" as CatLook

// The preset/Custom colour choice on a settings page, driven with the cat colours spec.
// A user pick is an assignment to `value`, as the DMS dropdown and colour picker do.
Item {
    id: stage
    width: 400
    height: 600

    readonly property var mocha: ["#11111b", "#cdd6f4", "#f5c2e7", "#45475a"]
    readonly property var materialLight: ["#1d1b20", "#fef7ff", "#6750a4", "#e8def8"]
    readonly property var roleKeys: ["catOutline", "catFill", "catAccent", "catDesk"]

    Component {
        id: serviceComponent
        FakePluginService {}
    }

    Component {
        id: pageComponent
        PluginSettings {
            pluginId: "dmsBongocat"
            ColourChoiceSetting {
                objectName: "catColours"
                spec: CatLook.catColourChoice
                label: "Cat colours"
            }
        }
    }

    TestCase {
        name: "ColourChoiceSetting"
        when: windowShown

        property var service
        property var choice

        function init() {
            Theme.isLightMode = false;
        }

        // Opens the page the way DMS does: create it, then hand it the pluginService.
        function openPage(stored) {
            service = createTemporaryObject(serviceComponent, stage, { store: stored || {} });
            const page = createTemporaryObject(pageComponent, stage);
            page.pluginService = service;
            choice = findChild(page, "catColours");
            tryVerify(() => pickers().every(p => p.isInitialized), 1000, "pickers loaded");
            wait(0); // let pending pluginDataChanged reloads run
            return page;
        }

        function dropdown() { return findChild(choice, "choice"); }
        function pickers() { return ["outline", "fill", "accent", "desk"].map(r => findChild(choice, "picker_" + r)); }
        function shown() { return pickers().map(p => p.value.toString()); }
        function stored() { return stage.roleKeys.map(k => service.store[k]); }

        function test_pickersAreLabelledByColourRole() {
            openPage();
            compare(pickers().map(p => p.label), ["Outline", "Fill", "Accent", "Desk"]);
            compare(dropdown().label, "Cat colours");
            compare(dropdown().options.map(o => o.label), ["Catppuccin Mocha", "Material light", "Auto", "Custom"]);
        }

        function test_newPageShowsMocha() {
            openPage();
            compare(dropdown().value, "mocha");
            compare(shown(), stage.mocha);
        }

        function test_pickingAPresetFillsAndSavesThePickers() {
            openPage();
            dropdown().value = "materialLight";
            compare(shown(), stage.materialLight);
            compare(service.store.catColours, "materialLight");
            compare(stored(), stage.materialLight);
            wait(0);
            compare(dropdown().value, "materialLight", "filling the pickers does not switch to Custom");
        }

        function test_editingAPickerSwitchesToCustomAndKeepsAllColours() {
            openPage();
            dropdown().value = "materialLight";
            pickers()[1].value = "#123456";
            compare(dropdown().value, "custom");
            compare(service.store.catColours, "custom");
            const want = ["#1d1b20", "#123456", "#6750a4", "#e8def8"];
            compare(shown(), want);
            compare(stored(), want);
            wait(0);
            compare(shown(), want, "still there after the store reloads the page");
        }

        function test_choosingCustomKeepsThePickerColours() {
            openPage({ catColours: "materialLight" });
            dropdown().value = "custom";
            compare(shown(), stage.materialLight);
            compare(stored(), stage.materialLight);
        }

        function test_choosingAPresetAgainReplacesCustomColours() {
            openPage({ catColours: "custom", catOutline: "#010203", catFill: "#040506", catAccent: "#070809", catDesk: "#0a0b0c" });
            compare(shown(), ["#010203", "#040506", "#070809", "#0a0b0c"]);
            dropdown().value = "mocha";
            compare(shown(), stage.mocha);
            compare(stored(), stage.mocha);
        }

        function test_pickersAreEditableExceptUnderAuto() {
            openPage();
            for (const c of ["mocha", "materialLight", "custom"]) {
                dropdown().value = c;
                verify(pickers().every(p => p.enabled), c);
            }
            dropdown().value = "auto";
            verify(pickers().every(p => !p.enabled), "read-only under Auto");
        }

        function test_autoShowsThePresetInUseAndFollowsDarkLightModeLive() {
            openPage();
            dropdown().value = "auto";
            compare(shown(), stage.mocha);
            Theme.isLightMode = true;
            compare(shown(), stage.materialLight);
            compare(stored(), stage.materialLight);
            wait(0);
            compare(dropdown().value, "auto", "theme switch is no edit");
            Theme.isLightMode = false;
            compare(shown(), stage.mocha);
            compare(dropdown().value, "auto");
        }

        function test_autoOpenedInLightModeShowsMaterialLight() {
            // Saved in dark mode, the page opens in light mode.
            Theme.isLightMode = true;
            openPage({ catColours: "auto", catOutline: "#11111b", catFill: "#cdd6f4", catAccent: "#f5c2e7", catDesk: "#45475a" });
            compare(dropdown().value, "auto");
            compare(shown(), stage.materialLight);
        }
    }
}
