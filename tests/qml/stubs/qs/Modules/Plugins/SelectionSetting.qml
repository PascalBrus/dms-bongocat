import QtQuick

// The storage logic of DMS 2.1.2 SelectionSetting.qml, without the dropdown UI.
// The user picking an option is `value = <option value>`.
Column {
    id: root

    required property string settingKey
    required property string label
    property string description: ""
    required property var options
    property string defaultValue: ""
    property string value: defaultValue

    width: parent.width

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
        if (settings && settings.pluginService)
            value = settings.loadValue(settingKey, defaultValue);
    }

    Component.onCompleted: loadValue()

    onValueChanged: {
        const settings = findSettings(root.parent);
        if (settings)
            settings.saveValue(settingKey, value);
    }
}
