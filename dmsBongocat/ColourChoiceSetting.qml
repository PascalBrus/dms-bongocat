import QtQuick
import qs.Common
import qs.Modules.Plugins
import "ColourChoice.js" as ColourChoice

// A colour choice on the settings page: a dropdown of colour presets plus Custom, and one
// colour picker per colour role (spec: see ColourChoice.js).
// - Picking a preset fills the pickers. Choosing Custom keeps what they show.
// - Editing a picker switches the dropdown to Custom; the pickers keep all colours.
// - Under a theme-following preset (Auto, Adaptive) the pickers are read-only and show
//   the preset in use, refilled whenever env changes.
// Every control saves its own setting key, so the widget reads the dropdown value and the
// pickers' colours (the Custom set) from its pluginData.
Column {
    id: root

    required property var spec
    required property string label
    property string description: ""
    // What theme-following presets read; the cat's Auto reads isLightMode.
    property var env: ({ isLightMode: Theme.isLightMode })

    readonly property string choice: dropdown.value
    readonly property bool followsTheme: ColourChoice.followsTheme(spec, choice)

    width: parent.width
    spacing: Theme.spacingM

    // PluginSettings calls this on its direct children whenever the stored data changes.
    function loadValue() {
        dropdown.loadValue();
        for (let i = 0; i < pickers.count; i++)
            pickers.itemAt(i)?.loadValue();
    }

    // Shows the chosen preset's colours in the pickers (each picker saves its own).
    function fill() {
        const choice = dropdown.value;
        if (choice === ColourChoice.custom)
            return;
        const colours = ColourChoice.presetColours(spec, choice, env);
        for (let i = 0; i < pickers.count; i++) {
            const picker = pickers.itemAt(i);
            if (picker)
                picker.value = colours[picker.modelData.role];
        }
    }

    onEnvChanged: fill()

    SelectionSetting {
        id: dropdown
        objectName: "choice"
        settingKey: root.spec.key
        label: root.label
        description: root.description
        options: root.spec.options
        defaultValue: root.spec.defaultChoice
        onValueChanged: root.fill()
    }

    Repeater {
        id: pickers
        model: root.spec.roles

        ColorSetting {
            required property var modelData
            objectName: "picker_" + modelData.role
            settingKey: modelData.key
            label: modelData.label
            defaultValue: ColourChoice.presetColours(root.spec, root.spec.defaultChoice, root.env)[modelData.role]
            // ColorSetting has no read-only mode; disabled is the closest.
            enabled: !root.followsTheme
            opacity: enabled ? 1 : 0.5

            onValueChanged: {
                if (!isInitialized)
                    return;
                const next = ColourChoice.choiceAfterEdit(root.spec, dropdown.value, modelData.role, value.toString(), root.env);
                if (next !== dropdown.value)
                    dropdown.value = next;
            }
            // Saved colours can be stale (Auto saved in the other mode): show the preset now.
            onIsInitializedChanged: if (isInitialized) root.fill()
        }
    }
}
