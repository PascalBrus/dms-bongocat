// The paw state model: which paws are down for which key categories. Pure JS, shared
// by QML and the node tests. Time-driven, so it needs no timers: a tapped paw holds the
// time it lifts, and the widget asks again at nextDeadline().
//
// State: { left, right, nextLeft, holds, extraHolds }
//   left/right   { until, held }: a Tap lifts at `until`; a Held paw stays down until
//                its Modifier is released
//   nextLeft     whose turn the next Tap or Held paw is when both paws are free
//   holds        the held paws ("left"/"right") in the order their Modifiers came down
//   extraHolds   Modifiers held beyond the two paws, released before any paw lifts
.pragma library

// The Tap timer setting, shared by the settings slider and the widget.
var tapTimer = { key: "tapTimer", defaultValue: 100, minimum: 50, maximum: 300, step: 10 };

// A stored Tap timer value -> the Tap duration in ms, snapped and clamped to the slider.
function tapMs(stored) {
    var v = Number(stored);
    if (stored === undefined || stored === null || stored === "" || !isFinite(v))
        return tapTimer.defaultValue;
    v = Math.round(v / tapTimer.step) * tapTimer.step;
    return Math.min(tapTimer.maximum, Math.max(tapTimer.minimum, v));
}

// Both paws up.
function rest() {
    return { left: { until: 0, held: false }, right: { until: 0, held: false },
             nextLeft: true, holds: [], extraHolds: 0 };
}

function copy(state) {
    return { left: { until: state.left.until, held: state.left.held },
             right: { until: state.right.until, held: state.right.held },
             nextLeft: state.nextLeft, holds: state.holds.slice(), extraHolds: state.extraHolds };
}

function isDown(paw, now) {
    return paw.held || now < paw.until;
}

// The paws not held by a Modifier, by side, in turn order.
function freeSides(state) {
    var order = state.nextLeft ? ["left", "right"] : ["right", "left"];
    return order.filter(function (side) { return !state[side].held; });
}

// The free paw whose turn it is; with both free, the turn passes on.
function takeTurn(s, free) {
    if (free.length === 2)
        s.nextLeft = !s.nextLeft;
    return free[0];
}

// A key of `category` pressed at `now`; Taps and Slams last `tapMs`.
function press(state, category, now, tapMs) {
    var s = copy(state);
    var free = freeSides(s);
    if (category === "modifier") {
        if (!free.length) {
            s.extraHolds++;
            return s;
        }
        var side = takeTurn(s, free);
        s[side].held = true;
        s.holds.push(side);
        return s;
    }
    var down = free.filter(function (side) { return isDown(s[side], now); });
    var slam = category === "space" || category === "enter";
    var tapped;
    if (slam || down.length === free.length)
        tapped = free;                                   // Slam, or restart every tapped paw
    else if (down.length)
        tapped = free.filter(function (side) { return down.indexOf(side) === -1; });
    else
        tapped = [takeTurn(s, free)];
    tapped.forEach(function (side) { s[side].until = now + tapMs; });
    return s;
}

// A key of `category` released at `now`. Only Modifiers send releases; without knowing
// which Modifier it was, the most recently held paw lifts.
function release(state, category, now) {
    if (category !== "modifier")
        return state;
    var s = copy(state);
    if (s.extraHolds > 0) {
        s.extraHolds--;
    } else if (s.holds.length) {
        var side = s.holds.pop();
        s[side] = { until: 0, held: false };
    }
    return s;
}

// The paw layers to draw at `now`, left then right.
function layers(state, now) {
    return [isDown(state.left, now) ? "pawL_down" : "pawL_up",
            isDown(state.right, now) ? "pawR_down" : "pawR_up"];
}

// When the pose next changes after `now`, or null if no Tap is running.
function nextDeadline(state, now) {
    var due = [state.left, state.right]
        .filter(function (paw) { return !paw.held && paw.until > now; })
        .map(function (paw) { return paw.until; });
    return due.length ? Math.min.apply(null, due) : null;
}
