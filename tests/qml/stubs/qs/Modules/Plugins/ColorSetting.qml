import QtQuick
import qs.Common

// The storage logic of DMS 2.1.2 ColorSetting.qml, without the swatch and colour picker.
// The user picking a colour is `value = <colour>` (the picker callback does just that).
Column {
    id: root

    required property string settingKey
    required property string label
    property string description: ""
    property color defaultValue: Theme.primary
    property color value: defaultValue

    width: parent.width

    property bool isInitialized: false

    function findSettings(item) {
        while (item) {
            if (item.saveValue !== undefined && item.loadValue !== undefined)
                return item;
            item = item.parent;
        }
        return null;
    }

    function loadValue() {
        const settings = findSettings(root.parent);
        if (!settings || !settings.pluginService)
            return;
        const loadedValue = settings.loadValue(settingKey, defaultValue);
        value = typeof loadedValue === "string" ? loadedValue : defaultValue;
        isInitialized = true;
    }

    Component.onCompleted: Qt.callLater(loadValue)

    onValueChanged: {
        if (!isInitialized)
            return;
        const settings = findSettings(root.parent);
        if (settings)
            settings.saveValue(settingKey, value.toString());
    }
}
