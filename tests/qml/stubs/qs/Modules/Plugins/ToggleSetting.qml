import QtQuick
import qs.Common

// The storage logic of DMS 2.1.2 ToggleSetting.qml, without the label and DToggle.
// The user flipping the switch is `value = <bool>` (the DToggle callback does just that).
Row {
    id: root

    required property string settingKey
    required property string label
    property string description: ""
    property bool defaultValue: false
    property bool value: defaultValue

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
        if (settings && settings.pluginService) {
            value = settings.loadValue(settingKey, defaultValue);
            isInitialized = true;
        }
    }

    Component.onCompleted: Qt.callLater(loadValue)

    onValueChanged: {
        if (!isInitialized)
            return;
        const settings = findSettings(root.parent);
        if (settings)
            settings.saveValue(settingKey, value);
    }
}
