// Slider settings. Each model describes its sliders once, in one shape, and both the
// settings page (SettingSlider.qml) and the widget read that description:
//   { key, label, description?, defaultValue, minimum, maximum, step, unit }
// Pure JS, shared by QML and the node tests.
.pragma library

// A stored value -> the value to use: snapped to the step and kept in range, the default
// when nothing usable is stored.
function value(setting, stored) {
    var v = Number(stored);
    if (stored === undefined || stored === null || stored === "" || !isFinite(v))
        return setting.defaultValue;
    v = Math.round(v / setting.step) * setting.step;
    return Math.min(setting.maximum, Math.max(setting.minimum, v));
}

// The slider's label, with the default in it.
function label(setting) {
    return setting.label + " (default " + setting.defaultValue + " " + setting.unit + ")";
}
