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

    SettingSlider {
        objectName: "tapTimer"
        setting: PawModel.tapTimer
    }

    SettingSlider {
        id: drowsyAfter
        objectName: "drowsyAfter"
        setting: SleepModel.drowsyAfter
    }

    SettingSlider {
        objectName: "asleepAfter"
        setting: SleepModel.asleepAfter
        minimum: SleepModel.asleepMinimum(drowsyAfter.value)
        // SliderSetting doesn't clamp its value to a raised minimum; this also saves it.
        onMinimumChanged: if (value < minimum) value = minimum
    }

    SettingSlider {
        objectName: "nopeFace"
        setting: NopeFace.duration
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
