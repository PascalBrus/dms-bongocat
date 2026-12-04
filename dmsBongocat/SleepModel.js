// The sleep stages (Idle with random blinks, Drowsy, Asleep) as a function of time since
// the last keypress. Pure JS, shared by QML and the node tests. Time-driven like
// PawModel.js: the state holds timestamps, and the widget asks what to draw at `now`.
// Randomness comes in as a draw in [0, 1) so tests can pin it.
.pragma library

// ---- Settings (seconds in pluginData; sliders described for Setting.js) ----

var drowsyAfter = { key: "drowsyAfter", label: "Drowsy after", defaultValue: 15, minimum: 5, maximum: 120, step: 1, unit: "s" };
var asleepAfter = { key: "asleepAfter", label: "Asleep after", defaultValue: 60, minimum: 30, maximum: 600, step: 1, unit: "s" };

// The Asleep slider's minimum: always above the Drowsy value.
function asleepMinimum(drowsySeconds) {
    return Math.max(asleepAfter.minimum, drowsySeconds + 1);
}

// pluginData -> { drowsyMs, asleepMs }. Defends against stored values that predate the
// Asleep-above-Drowsy rule. Not snapped or clamped, so tests can use sub-second times.
function timing(pluginData) {
    var drowsy = Number(pluginData && pluginData[drowsyAfter.key]) || drowsyAfter.defaultValue;
    var asleep = Number(pluginData && pluginData[asleepAfter.key]) || asleepAfter.defaultValue;
    return { drowsyMs: drowsy * 1000, asleepMs: Math.max(asleep, drowsy + 1) * 1000 };
}

// ---- Stages and blinks ----

var blinkMs = 150;
var blinkGapMinMs = 2000;
var blinkGapMaxMs = 6000;

function nextBlink(now, rand) {
    return now + blinkGapMinMs + rand * (blinkGapMaxMs - blinkGapMinMs);
}

// A fresh, awake cat at `now`. State: { lastPress, blinkAt }.
function awake(now, rand) {
    return { lastPress: now, blinkAt: nextBlink(now, rand) };
}

// Any press, a Modifier included, wakes the cat at once.
function pressed(state, now, rand) {
    return awake(now, rand);
}

// Once the current blink is over, draws when the next one starts.
function advance(state, now, rand) {
    if (now < state.blinkAt + blinkMs)
        return state;
    return { lastPress: state.lastPress, blinkAt: nextBlink(now, rand) };
}

// When the drawing next changes after `now`, or null once Asleep.
function nextDeadline(state, now, timing) {
    var drowsyAt = state.lastPress + timing.drowsyMs;
    var due = [state.blinkAt, state.blinkAt + blinkMs]
        .filter(function (t) { return t < drowsyAt; }) // no blinks after Idle
        .concat([drowsyAt, state.lastPress + timing.asleepMs])
        .filter(function (t) { return t > now; });
    return due.length ? Math.min.apply(null, due) : null;
}

// "idle" | "drowsy" | "asleep" at `now`. timing: { drowsyMs, asleepMs }.
function stage(state, now, timing) {
    var since = now - state.lastPress;
    if (since >= timing.asleepMs)
        return "asleep";
    if (since >= timing.drowsyMs)
        return "drowsy";
    return "idle";
}

// The face layer to draw at `now`.
function face(state, now, timing) {
    var s = stage(state, now, timing);
    if (s === "asleep")
        return "face_asleep";
    if (s === "drowsy")
        return "face_drowsy";
    if (now >= state.blinkAt && now < state.blinkAt + blinkMs)
        return "face_blink";
    return "face_open";
}

// A pose's layers (bottom first) with the sleep face drawn in, plus the z bubble on top
// while Asleep. Only `face_open` is replaced, so another face in the pose (Nope) wins.
function dress(layers, state, now, timing) {
    if (layers.indexOf("face_open") === -1)
        return layers;
    var f = face(state, now, timing);
    var out = layers.map(function (l) { return l === "face_open" ? f : l; });
    if (f === "face_asleep")
        out.push("zzz");
    return out;
}
