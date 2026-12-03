// The Background: an optional card behind the cat. Pure JS, shared by QML and the node tests.
.pragma library

// The Background colour choice on the settings page (see ColourChoice.js for the shape).
// Its env is { surfaceContainer }.
var backgroundColourChoice = {
    key: "backgroundColour",
    defaultChoice: "adaptive",
    options: [
        { label: "Adaptive", value: "adaptive" },
        { label: "Mocha base", value: "mochaBase" },
        { label: "Material light", value: "materialLight" },
        { label: "Custom", value: "custom" }
    ],
    roles: [
        { role: "background", key: "backgroundCustom", label: "Background colour" }
    ],
    presets: {
        mochaBase: { background: "#1e1e2e" },
        materialLight: { background: "#f3f0f4" }
    },
    follows: {
        // Adaptive: the DMS theme's surfaceContainer, live.
        adaptive: function (env) { return { background: env.surfaceContainer }; }
    }
};
