// The Nope face: an Erase pulls it, and it lasts the set time after the last Erase.
// Time-driven like the paws, so it needs no timer of its own. Pure JS, shared by QML and
// the node tests.
.pragma library

// The Nope face slider (Setting.js).
var duration = { key: "nopeMs", label: "Nope face", defaultValue: 400, minimum: 100, maximum: 2000, step: 50, unit: "ms" };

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
