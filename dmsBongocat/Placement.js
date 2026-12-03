// Where a new Bongo Cat widget starts: top right, just below the bar's right section.
// DMS always puts a new desktop widget in the screen centre and offers no hook for a default
// spot, so the widget moves itself once, then leaves moving and resizing to DMS.
.pragma library

// Height Hyprland keeps free at the top of `monitorName` (the bar's exclusive zone),
// read from `hyprctl -j monitors` output. 0 when unknown.
function reservedTop(monitorsJson, monitorName) {
    var monitors;
    try {
        monitors = JSON.parse(monitorsJson);
    } catch (e) {
        return 0;
    }
    if (!Array.isArray(monitors))
        return 0;
    for (var i = 0; i < monitors.length; i++)
        if (monitors[i].name === monitorName && Array.isArray(monitors[i].reserved))
            return monitors[i].reserved[1] || 0;
    return 0;
}

// The position update for DMS's session data (SessionData.updateDesktopWidgetInstancePosition),
// or null when the widget was placed before. `stored` is the widget's saved position.
// opts: { reservedTop, gap, synced, screenWidth, screenHeight }; with `synced`, DMS stores
// offsets as fractions of the screen.
function defaultSpot(stored, opts) {
    if (stored && stored.bongoCatPlaced)
        return null;
    var x = opts.gap;
    var y = opts.reservedTop + opts.gap;
    if (opts.synced) {
        x = x / opts.screenWidth;
        y = y / opts.screenHeight;
    }
    // anchorX "end": x is the distance from the right edge. anchorY undefined = from the top.
    return { x: x, anchorX: "end", y: y, anchorY: undefined, bongoCatPlaced: true };
}
