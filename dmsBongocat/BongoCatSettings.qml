import QtQuick
import qs.Common
import qs.Modules.Plugins
import qs.DCommon.Widgets
import "CatLook.js" as CatLook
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

    ColourChoiceSetting {
        objectName: "catColours"
        spec: CatLook.catColourChoice
        label: "Cat colours"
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
}
