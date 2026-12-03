// Reading the key hook's socket2 events, and the placeholder Tap. Pure JS, shared by QML
// and the node tests.
.pragma library

var categories = { space: true, enter: true, erase: true, typing: true, modifier: true };

// One Hyprland raw event (`name>>data` on socket2) -> what the cat does with it:
//   { kind: "key", category, edge }  for `custom>>bongocat,<category>,<press|release>`
//   { kind: "reload" }               for `configreloaded>>` (the hook must be injected again)
//   null                             for anything else, and for every key event while locked
function parse(name, data, locked) {
    if (name === "configreloaded")
        return { kind: "reload" };
    if (name !== "custom" || locked)
        return null;
    var parts = String(data).split(",");
    if (parts.length !== 3 || parts[0] !== "bongocat" || !categories[parts[1]])
        return null;
    var edge = parts[2];
    if (edge !== "press" && !(edge === "release" && parts[1] === "modifier"))
        return null;
    return { kind: "key", category: parts[1], edge: edge };
}

// ---- Lua code the plugin runs with `hyprctl eval` ----

// file:// URL (Qt.resolvedUrl) -> local path.
function localPath(url) {
    return decodeURIComponent(String(url).replace(/^file:\/\//, ""));
}

// Loads the hook (which closes the gate), then sets the gate, in one call so nothing
// can run in between.
function injectCode(path, gateOn) {
    if (path.indexOf("]==]") !== -1)
        throw new Error("unsupported hook path: " + path);
    return "dofile([==[" + path + "]==]); bongocat_set_gate(" + (gateOn === true) + ")";
}

function gateCode(on) {
    return "if bongocat_set_gate then bongocat_set_gate(" + (on === true) + ") end";
}

function stopCode() {
    return "if bongocat_stop then bongocat_stop() end";
}

// hyprctl eval prints `ok` or `error: <message>` on stdout. Returns the toast text, or ""
// when the injection worked.
function failureMessage(stdout, exitCode) {
    if (exitCode === 0)
        return "";
    var err = String(stdout).trim().replace(/^error:\s*/, "");
    return "Bongo Cat: key hook failed to load: " + (err || "hyprctl exited with code " + exitCode);
}

// ---- Placeholder Tap, until the real paw model (#19) ----
// Time-driven so it needs no timers: each paw holds the time it lifts (0 = up).

var tapMs = 100;

function idle() {
    return { leftUntil: 0, rightUntil: 0, nextLeft: true };
}

// A press at `now`: the next paw in turn comes down for tapMs.
function tap(state, now) {
    return {
        leftUntil: state.nextLeft ? now + tapMs : state.leftUntil,
        rightUntil: state.nextLeft ? state.rightUntil : now + tapMs,
        nextLeft: !state.nextLeft
    };
}

// The art layers to draw at `now`, bottom layer first.
function pose(state, now) {
    return ["body", "face_open",
            now < state.leftUntil ? "pawL_down" : "pawL_up",
            now < state.rightUntil ? "pawR_down" : "pawR_up"];
}

// When the pose next changes after `now`, or null if it is at rest.
function nextDeadline(state, now) {
    var due = [state.leftUntil, state.rightUntil].filter(function (t) { return t > now; });
    return due.length ? Math.min.apply(null, due) : null;
}
