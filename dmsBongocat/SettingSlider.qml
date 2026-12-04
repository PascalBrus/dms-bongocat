import QtQuick
import qs.Modules.Plugins
import "Setting.js" as Setting

// A DMS slider for one setting description (Setting.js).
SliderSetting {
    required property var setting

    settingKey: setting.key
    label: Setting.label(setting)
    description: setting.description ?? ""
    minimum: setting.minimum
    maximum: setting.maximum
    defaultValue: setting.defaultValue
    unit: setting.unit
    // DMS's SliderSetting has no step: snap here (the raw value saves first, then this).
    onValueChanged: {
        const snapped = Setting.value(setting, value);
        if (snapped !== value)
            value = snapped;
    }
}
