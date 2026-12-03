import QtQuick
import qs.Common
import qs.Modules.Plugins
import qs.DCommon.Widgets
import "Background.js" as Background
import "CatLook.js" as CatLook
import "NopeFace.js" as NopeFace
import "PawModel.js" as PawModel
import "SleepModel.js" as SleepModel

// Shown per widget under Settings -> Desktop Widgets -> Bongo Cat, above DMS's own
// Behavior card that holds the two toggles named here.
PluginSettings {
    id: root
    pluginId: "dmsBongocat"

    StyledText {
        width: parent.width
        wrapMode: Text.WordWrap
        textFormat: Text.StyledText
        text: "Turn on <i>Show on overlay</i> and <i>Click through</i> in this widget's DMS settings."
        font.pixelSize: Theme.fontSizeSmall
        color: Theme.surfaceVariantText
    }

    SliderSetting {
        objectName: "tapTimer"
        settingKey: PawModel.tapTimer.key
        label: "Tap timer (default " + PawModel.tapTimer.defaultValue + " ms)"
        description: "How long a paw stays down for each key."
        minimum: PawModel.tapTimer.minimum
        maximum: PawModel.tapTimer.maximum
        defaultValue: PawModel.tapTimer.defaultValue
        unit: "ms"
        // DMS's SliderSetting has no step: snap to 10 ms (the snapped value saves too).
        onValueChanged: {
            const snapped = PawModel.tapMs(value);
            if (snapped !== value)
                value = snapped;
        }
    }

    SliderSetting {
        id: drowsyAfter
        objectName: "drowsyAfter"
        settingKey: "drowsyAfter"
        label: "Drowsy after (default " + SleepModel.drowsyDefault + " s)"
        minimum: 5
        maximum: 120
        defaultValue: SleepModel.drowsyDefault
        unit: "s"
    }

    SliderSetting {
        objectName: "asleepAfter"
        settingKey: "asleepAfter"
        label: "Asleep after (default " + SleepModel.asleepDefault + " s)"
        minimum: SleepModel.asleepMinimum(drowsyAfter.value)
        maximum: 600
        defaultValue: SleepModel.asleepDefault
        unit: "s"
        // SliderSetting doesn't clamp its value to a raised minimum; this also saves it.
        onMinimumChanged: if (value < minimum) value = minimum
    }

    SliderSetting {
        objectName: "nopeFace"
        settingKey: "nopeMs"
        label: "Nope face (default " + NopeFace.defaultMs + " ms)"
        minimum: NopeFace.minMs
        maximum: NopeFace.maxMs
        defaultValue: NopeFace.defaultMs
        unit: "ms"
        // SliderSetting has no step: snap here (the raw value is saved first, then this).
        onValueChanged: {
            const snapped = NopeFace.durationMs(value);
            if (snapped !== value)
                value = snapped;
        }
    }

    ColourChoiceSetting {
        objectName: "catColours"
        spec: CatLook.catColourChoice
        label: "Cat colours"
    }

    // ---- Background ----

    ToggleSetting {
        objectName: "background"
        settingKey: "background"
        label: "Background"
        description: "A rounded card behind the cat."
        defaultValue: false
    }

    ColourChoiceSetting {
        objectName: "backgroundColour"
        spec: Background.backgroundColourChoice
        label: "Background colour"
        env: ({ surfaceContainer: Theme.surfaceContainer })
    }
}
