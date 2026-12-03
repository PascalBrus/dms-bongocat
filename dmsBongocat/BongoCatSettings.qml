import QtQuick
import qs.Common
import qs.Modules.Plugins
import qs.DCommon.Widgets
import "CatLook.js" as CatLook
import "PawModel.js" as PawModel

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
}
