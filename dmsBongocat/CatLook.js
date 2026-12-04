// How the cat looks: which art layers are stacked, which colour each colour role gets,
// and how grid cells land on device pixels. Pure JS, shared by QML and the node tests.
.pragma library

// Catppuccin Mocha cat colours (the default colour preset).
var mocha = { outline: "#11111b", fill: "#cdd6f4", accent: "#f5c2e7", desk: "#45475a" };
// Material light cat colours.
var materialLight = { outline: "#1d1b20", fill: "#fef7ff", accent: "#6750a4", desk: "#e8def8" };

// The Cat colours choice on the settings page (see ColourChoice.js for the shape).
var catColourChoice = {
    key: "catColours",
    defaultChoice: "mocha",
    options: [
        { label: "Catppuccin Mocha", value: "mocha" },
        { label: "Material light", value: "materialLight" },
        { label: "Auto", value: "auto" },
        { label: "Custom", value: "custom" }
    ],
    roles: [
        { role: "outline", key: "catOutline", label: "Outline" },
        { role: "fill", key: "catFill", label: "Fill" },
        { role: "accent", key: "catAccent", label: "Accent" },
        { role: "desk", key: "catDesk", label: "Desk" }
    ],
    presets: { mocha: mocha, materialLight: materialLight },
    follows: {
        // Auto: Mocha in DMS dark mode, Material light in light mode.
        auto: function (env) { return env.isLightMode ? materialLight : mocha; }
    }
};

var roleKeys = { K: "outline", W: "fill", P: "accent", D: "desk" };

// The layers of the rest pose, bottom layer first.
function restPose() {
    return ["body", "face_open", "pawL_up", "pawR_up"];
}

// rows: one art layer (strings of role letters, "." = empty). Returns its painted cells.
function layerCells(rows, colours) {
    var out = [];
    for (var y = 0; y < rows.length; y++)
        for (var x = 0; x < rows[y].length; x++) {
            var key = roleKeys[rows[y][x]];
            if (key)
                out.push({ x: x, y: y, color: colours[key] });
        }
    return out;
}

// Start and size, in whole pixels, of grid cell `index` when one cell is `cell` pixels wide.
// Rounding both edges keeps neighbouring cells flush: crisp edges, no seams, no overlap.
function cellSpan(index, cell) {
    var start = Math.round(index * cell);
    return { start: start, size: Math.round((index + 1) * cell) - start };
}
