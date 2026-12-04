// Reading the key hook's socket2 events. Pure JS, shared by QML
// and the node tests.
.pragma library

// The key category names, as the hook sends them (bongocat.lua).
var categories = { space: "space", enter: "enter", erase: "erase", typing: "typing", modifier: "modifier" };

function isCategory(name) {
    return Object.prototype.hasOwnProperty.call(categories, name);
}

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
    if (parts.length !== 3 || parts[0] !== "bongocat" || !isCategory(parts[1]))
        return null;
    var edge = parts[2];
    if (edge !== "press" && !(edge === "release" && parts[1] === categories.modifier))
        return null;
    return { kind: "key", category: parts[1], edge: edge };
}

// ---- Lua code the plugin runs with `hyprctl eval` ----

// file:// URL (Qt.resolvedUrl) -> local path.
function localPath(url) {
    return decodeURIComponent(String(url).replace(/^file:\/\//, ""));
}

// A fresh owner id: one per cat, so the hook knows when the last cat has stopped.
function newOwner() {
    return "cat" + Date.now().toString(36) + Math.floor(Math.random() * 1e9).toString(36);
}

function checkOwner(owner) {
    if (!/^[A-Za-z0-9_]+$/.test(String(owner)))
        throw new Error("unsupported owner id: " + owner);
    return owner;
}

// Loads the hook (which closes the gate), registers `owner`, then sets the gate, in one
// call so nothing can run in between.
function injectCode(path, owner, gateOn) {
    if (path.indexOf("]==]") !== -1)
        throw new Error("unsupported hook path: " + path);
    return "dofile([==[" + path + "]==]); bongocat_start(\"" + checkOwner(owner) + "\"); bongocat_set_gate(" + (gateOn === true) + ")";
}

function gateCode(on) {
    return "if bongocat_set_gate then bongocat_set_gate(" + (on === true) + ") end";
}

// `owner` stopped; the hook stops once no owner is left.
function stopCode(owner) {
    return "if bongocat_stop then bongocat_stop(\"" + checkOwner(owner) + "\") end";
}

// hyprctl eval prints `ok` or `error: <message>` on stdout. Returns the toast text, or ""
// when the injection worked.
function failureMessage(stdout, exitCode) {
    if (exitCode === 0)
        return "";
    var err = String(stdout).trim().replace(/^error:\s*/, "");
    return failureText(err || "hyprctl exited with code " + exitCode);
}

// The toast text for a key hook that failed to load for `reason`.
function failureText(reason) {
    return "Bongo Cat: key hook failed to load: " + reason;
}
