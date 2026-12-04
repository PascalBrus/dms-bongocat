// A colour choice: a dropdown of colour presets plus Custom, and one colour picker per
// colour role. Used for the cat colours and the Background. Pure JS, shared by QML and
// the node tests.
//
// A spec describes one choice:
//   key           setting key of the dropdown
//   defaultChoice preset used when nothing (or something unknown) is stored
//   options       dropdown entries [{ label, value }], Custom's value is "custom"
//   roles         [{ role, key, label }]: a colour role and the setting key of its picker
//   presets       { value: { role: colour } } fixed colour presets
//   follows       { value: function(env) -> { role: colour } } presets that follow the
//                 DMS theme (Auto, Adaptive); their pickers are read-only
// env is what the theme-following presets read, e.g. { isLightMode }.
.pragma library

var custom = "custom";

// True when choice follows the DMS theme (Auto, Adaptive): its pickers are read-only.
function followsTheme(spec, choice) {
    return !!(spec.follows && spec.follows[choice]);
}

function isPreset(spec, choice) {
    return followsTheme(spec, choice) || !!spec.presets[choice];
}

// The colours of a preset (or a theme-following choice) right now: { role: colour }.
// Anything that isn't a preset gives the default preset.
function presetColours(spec, choice, env) {
    if (!isPreset(spec, choice))
        choice = spec.defaultChoice;
    if (followsTheme(spec, choice))
        return spec.follows[choice](env || {});
    return spec.presets[choice];
}

// The colours to draw with: { role: colour }.
// stored maps setting keys to saved colours; Custom draws with them, and a colour that
// was never saved comes from the default preset.
function resolve(spec, choice, stored, env) {
    if (choice !== custom)
        return presetColours(spec, choice, env);
    var fallback = presetColours(spec, spec.defaultChoice, env);
    var out = {};
    for (var i = 0; i < spec.roles.length; i++) {
        var r = spec.roles[i];
        var saved = stored ? stored[r.key] : undefined;
        out[r.role] = typeof saved === "string" && saved !== "" ? saved : fallback[r.role];
    }
    return out;
}

function sameColour(a, b) {
    return String(a).toLowerCase() === String(b).toLowerCase();
}

// The choice after the picker for role was set to colour. A preset filling its own
// pickers keeps the preset; any other colour turns a fixed preset into Custom, which
// keeps the colours the pickers already show. Theme-following choices stay: their
// pickers are read-only and only change when the theme does.
function choiceAfterEdit(spec, choice, role, colour, env) {
    if (choice === custom || followsTheme(spec, choice) || !spec.presets[choice])
        return choice;
    return sameColour(spec.presets[choice][role], colour) ? choice : custom;
}
