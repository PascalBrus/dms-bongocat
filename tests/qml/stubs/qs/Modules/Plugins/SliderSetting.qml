import QtQuick

// The storage logic of DMS 2.1.2 SliderSetting.qml, without the DSlider UI (which has no
// step: SliderSetting doesn't forward it). The user dragging is `value = <int>`. Like the
// real one, `value` is not clamped to minimum/maximum.
Column {
    id: root

    required property string settingKey
    required property string label
    property string description: ""
    property int defaultValue: 0
    property int value: defaultValue
    property int minimum: 0
    property int maximum: 100
    property string unit: ""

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
