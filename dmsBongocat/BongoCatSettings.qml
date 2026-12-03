import QtQuick
import qs.Common
import qs.Modules.Plugins
import qs.DCommon.Widgets
import "CatLook.js" as CatLook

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
}
