// The Nope face: an Erase pulls it, and it lasts the set time after the last Erase.
// Time-driven like the paws, so it needs no timer of its own. Pure JS, shared by QML and
// the node tests.
.pragma library

// The Nope face slider (setting key `nopeMs`).
var defaultMs = 400;
var minMs = 100;
var maxMs = 2000;
var stepMs = 50;

// A stored slider value -> the duration to use: snapped to the step and kept in range,
// the default when nothing usable is stored.
function durationMs(stored) {
    var v = Number(stored);
    if (stored === undefined || stored === null || stored === "" || !isFinite(v))
        return defaultMs;
    return Math.min(maxMs, Math.max(minMs, Math.round(v / stepMs) * stepMs));
}

// No Erase yet.
function none() {
    return { until: 0 };
}

// An Erase at `now`: the face shows for `ms` from now.
function erase(state, now, ms) {
    return { until: now + ms };
}

// `layers` (bottom first) with the face swapped for face_nope while it shows. Nope wins
// over every other face; the paws are left as they are.
function dress(layers, state, now) {
    if (now >= state.until)
        return layers;
    return layers.map(function (l) { return l.indexOf("face_") === 0 ? "face_nope" : l; });
}

// When the face next changes after `now`, or null if it isn't showing.
function nextDeadline(state, now) {
    return state.until > now ? state.until : null;
}
