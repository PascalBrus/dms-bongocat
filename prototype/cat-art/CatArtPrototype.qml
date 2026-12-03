// PROTOTYPE, throwaway. Answers ticket "Draft the cat art": pixel or vector?
// Two variants of the cat (Pixel = QML squares, Vector = SVG paths in Shape),
// same layer set, same 32x25 canvas. Run:  qml6 prototype/cat-art/CatArtPrototype.qml [--variant=vector]
import QtQuick
import QtQuick.Window
import QtQuick.Shapes
import "PixelArt.js" as PixelArt

Window {
    id: win
    width: 1280; height: 800
    visible: true
    title: "PROTOTYPE · cat art · " + variants[variant]
    color: backgrounds[bgIndex].color

    // ---------- state ----------
    readonly property var variants: ["Pixel", "Vector"]
    property int variant: argVariant()
    readonly property var faces: ["open", "blink", "drowsy", "asleep", "nope"]
    property string face: (Qt.application.arguments.find(s => s.startsWith("--face=")) || "--face=open").substring(7)
    property bool pawLUp: argPaws()[0]
    property bool pawRUp: argPaws()[1]
    property int catWidth: 320
    property bool compare: Qt.application.arguments.indexOf("--compare") >= 0
    property bool drum: false
    property int paletteIndex: 0
    property int bgIndex: 0

    // Catppuccin Mocha: outline crust, fill text, accent pink, desk surface1
    readonly property var palettes: [
        { name: "Catppuccin Mocha", outline: "#11111b", fill: "#cdd6f4", accent: "#f5c2e7", desk: "#45475a" },
        { name: "Classic",        outline: "#1b1b1f", fill: "#fafafa", accent: "#f4a6b8", desk: "#d8b48c" },
        { name: "Material dark",  outline: "#e6e0e9", fill: "#2b2930", accent: "#d0bcff", desk: "#49454f" },
        { name: "Material light", outline: "#1d1b20", fill: "#fef7ff", accent: "#6750a4", desk: "#e8def8" }
    ]
    readonly property var backgrounds: [
        { name: "Mocha base", color: "#1e1e2e" },
        { name: "Dusk", color: "#5a6e8c" },
        { name: "Dark", color: "#141218" },
        { name: "Light", color: "#f3f0f4" }
    ]
    readonly property var pal: palettes[paletteIndex]

    function argVariant() {
        const a = Qt.application.arguments.find(s => s.startsWith("--variant="));
        return a && a.endsWith("vector") ? 1 : 0;
    }
    // --paws=ud : left up, right down. Default: both up (rest pose; a Tap brings a paw down)
    function argPaws() {
        const a = Qt.application.arguments.find(s => s.startsWith("--paws="));
        return a ? [a[7] === "u", a[8] === "u"] : [true, true];
    }
    function argShot() {
        const a = Qt.application.arguments.find(s => s.startsWith("--shot="));
        return a ? a.substring(7) : "";
    }

    // ---------- drum demo: fake typing to judge the art in motion ----------
    property bool tapLeftNext: true
    Timer { id: liftL; interval: 100; onTriggered: win.pawLUp = true }
    Timer { id: liftR; interval: 100; onTriggered: win.pawRUp = true }
    Timer { id: unNope; interval: 400; onTriggered: if (win.face === "nope") win.face = "open" }
    Timer {
        running: win.drum; repeat: true; interval: 90 + Math.random() * 140
        onTriggered: {
            interval = 90 + Math.random() * 160;
            const r = Math.random();
            if (r < 0.1) { win.pawLUp = win.pawRUp = false; liftL.restart(); liftR.restart(); }
            else if (r < 0.16) { win.face = "nope"; unNope.restart(); win.tap(); }
            else win.tap();
        }
    }
    // a Tap brings a paw DOWN for 100 ms; at rest paws are up
    function tap() {
        if (tapLeftNext) { pawLUp = false; liftL.restart(); } else { pawRUp = false; liftR.restart(); }
        tapLeftNext = !tapLeftNext;
    }
    onDrumChanged: { pawLUp = pawRUp = true; if (face === "nope") face = "open"; }

    // ---------- cat components ----------
    component PixelCat: Item {
        id: pc
        property string face
        property bool pawLUp
        property bool pawRUp
        property var pal
        readonly property int gw: PixelArt.art.w
        readonly property int gh: PixelArt.art.h
        readonly property real cell: width / gw
        height: width * gh / gw
        readonly property var layerOrder: ["body", "face_" + face, pawLUp ? "pawL_up" : "pawL_down",
                                            pawRUp ? "pawR_up" : "pawR_down", "zzz"]
        Repeater {
            model: ["body", "face_open", "face_blink", "face_drowsy", "face_asleep", "face_nope",
                    "pawL_down", "pawL_up", "pawR_down", "pawR_up", "zzz"]
            delegate: Item {
                id: layer
                required property string modelData
                anchors.fill: parent
                visible: pc.layerOrder.indexOf(modelData) >= 0 && (modelData !== "zzz" || pc.face === "asleep")
                z: modelData === "body" ? 0 : modelData.startsWith("face") ? 1 : modelData === "zzz" ? 3 : 2
                readonly property var cells: {
                    const out = [];
                    const rows = PixelArt.art.layers[modelData];
                    for (let y = 0; y < rows.length; y++)
                        for (let x = 0; x < rows[y].length; x++)
                            if (rows[y][x] !== ".") out.push({ x: x, y: y, r: rows[y][x] });
                    return out;
                }
                Repeater {
                    model: layer.cells
                    Rectangle {
                        required property var modelData
                        x: Math.floor(modelData.x * pc.cell); y: Math.floor(modelData.y * pc.cell)
                        width: Math.ceil(pc.cell) + 0.5; height: Math.ceil(pc.cell) + 0.5
                        color: modelData.r === "K" ? pc.pal.outline : modelData.r === "W" ? pc.pal.fill
                             : modelData.r === "P" ? pc.pal.accent : pc.pal.desk
                    }
                }
            }
        }
    }

    // Vector building blocks (inline components can't nest, so they live here)
    component Part: ShapePath {
        property alias d: svg.path
        strokeColor: win.pal.outline
        strokeWidth: 6
        fillColor: win.pal.fill
        capStyle: ShapePath.RoundCap
        joinStyle: ShapePath.RoundJoin
        PathSvg { id: svg }
    }
    component Layer: Shape {
        width: 320; height: 250
        preferredRendererType: Shape.CurveRenderer
        transform: Scale { xScale: parent ? parent.width / 320 : 1; yScale: xScale }
    }

    // Vector: viewBox 320 x 250 (= pixel grid x10), desk top at y=200.
    component VectorCat: Item {
        id: vc
        property string face
        property bool pawLUp
        property bool pawRUp
        property var pal
        height: width * 250 / 320
        readonly property string mouthW: "M 140 150 Q 150 162 160 150 Q 170 162 180 150"
        readonly property string blush: "M 60 154 a 12 6 0 1 0 24 0 a 12 6 0 1 0 -24 0 M 236 154 a 12 6 0 1 0 24 0 a 12 6 0 1 0 -24 0"

        // desk + body (with ears)
        Layer {
            Part { fillColor: win.pal.desk; d: "M -10 200 H 330 V 240 H -10 Z" }
            Part { d: "M 14 203 C 12 150 24 118 46 98 L 50 46 Q 54 34 64 42 L 104 78 Q 160 64 216 78 L 256 42 Q 266 34 270 46 L 274 98 C 296 118 308 150 306 203" }
            Part { strokeColor: "transparent"; fillColor: win.pal.accent; d: "M 56 90 L 59 56 L 90 80 Z M 264 90 L 261 56 L 230 80 Z" }
        }
        // faces
        Layer {
            visible: vc.face === "open"
            Part { strokeColor: "transparent"; fillColor: win.pal.outline; d: "M 90 130 a 10 10 0 1 0 20 0 a 10 10 0 1 0 -20 0 M 210 130 a 10 10 0 1 0 20 0 a 10 10 0 1 0 -20 0" }
            Part { strokeColor: "transparent"; fillColor: win.pal.fill; d: "M 98 126 a 3 3 0 1 0 6 0 a 3 3 0 1 0 -6 0 M 218 126 a 3 3 0 1 0 6 0 a 3 3 0 1 0 -6 0" }
        }
        Layer {
            visible: vc.face === "blink"
            Part { fillColor: "transparent"; d: "M 86 132 Q 100 127 114 132 M 206 132 Q 220 127 234 132" }
        }
        Layer {
            visible: vc.face === "drowsy"
            Part { fillColor: win.pal.outline; d: "M 90 126 A 10 10 0 0 0 110 126 Z M 210 126 A 10 10 0 0 0 230 126 Z" }
            Part { fillColor: "transparent"; d: "M 84 126 H 116 M 204 126 H 236" }
        }
        Layer {
            visible: vc.face === "asleep"
            Part { fillColor: "transparent"; d: "M 86 126 Q 100 144 114 126 M 206 126 Q 220 144 234 126" }
        }
        Layer {
            visible: vc.face === "nope"
            Part { fillColor: "transparent"; strokeWidth: 7; d: "M 88 114 L 112 130 L 88 146 M 232 114 L 208 130 L 232 146" }
            Part { fillColor: "transparent"; d: "M 138 156 Q 149 144 160 156 Q 171 168 182 156" }
        }
        Layer {
            visible: vc.face !== "nope"
            Part { fillColor: "transparent"; d: vc.mouthW }
        }
        Layer { Part { strokeColor: "transparent"; fillColor: win.pal.accent; d: vc.blush } }
        // paws (left drawn, right = mirrored path)
        Layer {
            visible: !vc.pawLUp
            Part { d: "M 56 202 C 56 168 116 168 116 202" }
            Part { fillColor: "transparent"; strokeWidth: 4; d: "M 78 186 v 10 M 94 186 v 10" }
        }
        Layer {
            visible: vc.pawLUp
            Part { d: "M 28 202 L 24 118 C 20 74 76 74 72 118 L 68 202" }
            Part { strokeColor: "transparent"; fillColor: win.pal.accent; d: "M 33 99 a 5 5 0 1 0 10 0 a 5 5 0 1 0 -10 0 M 43 92 a 5 5 0 1 0 10 0 a 5 5 0 1 0 -10 0 M 53 99 a 5 5 0 1 0 10 0 a 5 5 0 1 0 -10 0 M 36 116 a 12 9 0 1 0 24 0 a 12 9 0 1 0 -24 0" }
        }
        Layer {
            visible: !vc.pawRUp
            Part { d: "M 264 202 C 264 168 204 168 204 202" }
            Part { fillColor: "transparent"; strokeWidth: 4; d: "M 242 186 v 10 M 226 186 v 10" }
        }
        Layer {
            visible: vc.pawRUp
            Part { d: "M 292 202 L 296 118 C 300 74 244 74 248 118 L 252 202" }
            Part { strokeColor: "transparent"; fillColor: win.pal.accent; d: "M 287 99 a 5 5 0 1 0 -10 0 a 5 5 0 1 0 10 0 M 277 92 a 5 5 0 1 0 -10 0 a 5 5 0 1 0 10 0 M 267 99 a 5 5 0 1 0 -10 0 a 5 5 0 1 0 10 0 M 284 116 a 12 9 0 1 0 -24 0 a 12 9 0 1 0 24 0" }
        }
        // z bubble
        Layer {
            visible: vc.face === "asleep"
            Part { fillColor: "transparent"; strokeWidth: 5; d: "M 284 6 H 312 L 284 34 H 312 M 286 50 H 304 L 286 68 H 304" }
        }
    }

    // ---------- stage ----------
    Row {
        anchors.centerIn: parent
        anchors.verticalCenterOffset: -20
        spacing: 60
        Column {
            visible: win.compare || win.variant === 0
            spacing: 8
            PixelCat { width: win.catWidth; face: win.face; pawLUp: win.pawLUp; pawRUp: win.pawRUp; pal: win.pal }
            Text { visible: win.compare; text: "Pixel"; color: win.pal.outline; font.pixelSize: 14 }
        }
        Column {
            visible: win.compare || win.variant === 1
            spacing: 8
            VectorCat { width: win.catWidth; face: win.face; pawLUp: win.pawLUp; pawRUp: win.pawRUp; pal: win.pal }
            Text { visible: win.compare; text: "Vector"; color: win.pal.outline; font.pixelSize: 14 }
        }
    }

    // ---------- controls (visually distinct: dark pills) ----------
    component Btn: Rectangle {
        property string label
        property bool on: false
        signal clicked
        width: t.implicitWidth + 20; height: 30; radius: 15
        color: on ? "#ffcc00" : "#222"; border.color: "#000"
        Text { id: t; anchors.centerIn: parent; text: parent.label; color: parent.on ? "#000" : "#fff"; font.pixelSize: 13 }
        MouseArea { anchors.fill: parent; onClicked: parent.clicked() }
    }
    Column {
        anchors { top: parent.top; horizontalCenter: parent.horizontalCenter; topMargin: 14 }
        spacing: 8
        Row {
            spacing: 6; anchors.horizontalCenter: parent.horizontalCenter
            Repeater {
                model: win.faces
                Btn { required property string modelData; required property int index
                      label: (index + 1) + " " + modelData; on: win.face === modelData; onClicked: win.face = modelData }
            }
        }
        Row {
            spacing: 6; anchors.horizontalCenter: parent.horizontalCenter
            Btn { label: "A  left paw " + (win.pawLUp ? "up" : "down"); on: win.pawLUp; onClicked: win.pawLUp = !win.pawLUp }
            Btn { label: "L  right paw " + (win.pawRUp ? "up" : "down"); on: win.pawRUp; onClicked: win.pawRUp = !win.pawRUp }
            Btn { label: "P  palette: " + win.pal.name; onClicked: win.paletteIndex = (win.paletteIndex + 1) % win.palettes.length }
            Btn { label: "B  bg: " + win.backgrounds[win.bgIndex].name; onClicked: win.bgIndex = (win.bgIndex + 1) % win.backgrounds.length }
            Btn { label: "C  compare"; on: win.compare; onClicked: win.compare = !win.compare }
            Btn { label: "D  drum demo"; on: win.drum; onClicked: win.drum = !win.drum }
        }
        Row {
            spacing: 6; anchors.horizontalCenter: parent.horizontalCenter
            Text { text: "size (- / +):"; color: "#fff"; style: Text.Outline; styleColor: "#000"; anchors.verticalCenter: parent.verticalCenter }
            Repeater {
                model: [32, 64, 96, 128, 192, 320, 480, 640]
                Btn { required property int modelData; label: modelData + " px"; on: win.catWidth === modelData; onClicked: win.catWidth = modelData }
            }
        }
    }

    // state readout
    Text {
        anchors { left: parent.left; bottom: parent.bottom; margins: 12 }
        color: "#fff"; style: Text.Outline; styleColor: "#000"; font.family: "monospace"; font.pixelSize: 13
        text: `style=${win.variants[win.variant]}  face=${win.face}  left=${win.pawLUp ? "up" : "down"}  right=${win.pawRUp ? "up" : "down"}  `
            + `width=${win.catWidth}px  palette=${win.pal.name}  zzz=${win.face === "asleep"}`
    }

    // floating variant switcher
    Rectangle {
        anchors { bottom: parent.bottom; horizontalCenter: parent.horizontalCenter; bottomMargin: 16 }
        width: sw.implicitWidth + 24; height: 40; radius: 20; color: "#111"; border.color: "#ffcc00"; border.width: 2
        Row {
            id: sw; anchors.centerIn: parent; spacing: 16
            Text { text: "◀"; color: "#ffcc00"; font.pixelSize: 18; MouseArea { anchors.fill: parent; onClicked: win.variant = (win.variant + 1) % 2 } }
            Text { text: "PROTOTYPE  " + "AB"[win.variant] + " (" + win.variants[win.variant] + ")"; color: "#fff"; font.pixelSize: 15; font.bold: true }
            Text { text: "▶"; color: "#ffcc00"; font.pixelSize: 18; MouseArea { anchors.fill: parent; onClicked: win.variant = (win.variant + 1) % 2 } }
        }
    }

    // keyboard: these are the prototype window's own key events, not global input
    Item {
        focus: true
        Keys.onPressed: (e) => {
            const k = e.key;
            if (k === Qt.Key_Left || k === Qt.Key_Right) win.variant = (win.variant + 1) % 2;
            else if (k >= Qt.Key_1 && k <= Qt.Key_5) win.face = win.faces[k - Qt.Key_1];
            else if (k === Qt.Key_A) win.pawLUp = !win.pawLUp;
            else if (k === Qt.Key_L) win.pawRUp = !win.pawRUp;
            else if (k === Qt.Key_Space) { const up = !(win.pawLUp && win.pawRUp); win.pawLUp = win.pawRUp = up; }
            else if (k === Qt.Key_P) win.paletteIndex = (win.paletteIndex + 1) % win.palettes.length;
            else if (k === Qt.Key_B) win.bgIndex = (win.bgIndex + 1) % win.backgrounds.length;
            else if (k === Qt.Key_C) win.compare = !win.compare;
            else if (k === Qt.Key_D) win.drum = !win.drum;
            else if (k === Qt.Key_Minus) win.catWidth = Math.max(32, Math.round(win.catWidth / 1.25));
            else if (k === Qt.Key_Plus || k === Qt.Key_Equal) win.catWidth = Math.min(1200, Math.round(win.catWidth * 1.25));
            else return;
            e.accepted = true;
        }
    }

    // --shot=file.png: render once and quit (used to check the drafts headlessly)
    Timer {
        running: win.argShot() !== ""; interval: 600
        onTriggered: win.contentItem.grabToImage(r => { r.saveToFile(win.argShot()); Qt.quit(); })
    }
}
