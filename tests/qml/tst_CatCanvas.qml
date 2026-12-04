import QtQuick
import QtTest
import "../../dmsBongocat"
import "../../dmsBongocat/CatLook.js" as CatLook

Item {
    id: stage
    width: 400
    height: 300

    // A colour the cat never uses: wherever it shows through, the canvas is transparent.
    Rectangle {
        anchors.fill: parent
        color: "#00ff00"
    }

    CatCanvas {
        id: canvas
        width: 100
        height: 75
        layers: CatLook.restPose()
        colours: CatLook.mocha
    }

    TestCase {
        name: "CatCanvas"
        when: windowShown

        readonly property var mocha: ["#11111b", "#cdd6f4", "#f5c2e7", "#45475a"]

        function init() {
            canvas.width = 100;
            canvas.height = 75;
        }

        // Colour of grid cell (cx, cy), sampled at the cell's centre.
        function cellColour(img, cx, cy) {
            return img.pixel(canvas.catX + Math.floor((cx + 0.5) * canvas.cell),
                             canvas.catY + Math.floor((cy + 0.5) * canvas.cell));
        }

        function hex(c) {
            const s = String(Qt.rgba(c.r, c.g, c.b, 1));
            return s === "#00ff00" ? "transparent" : s;
        }

        function test_restPoseUsesMochaColourRoles() {
            waitForRendering(canvas);
            const img = grabImage(canvas);
            compare(hex(cellColour(img, 15, 17)), "#cdd6f4", "body fill");
            compare(hex(cellColour(img, 5, 4)), "#11111b", "ear outline");
            compare(hex(cellColour(img, 5, 6)), "#f5c2e7", "inner ear accent");
            compare(hex(cellColour(img, 10, 21)), "#45475a", "desk");
        }

        function test_upperLayersDrawOverTheBody() {
            waitForRendering(canvas);
            const img = grabImage(canvas);
            compare(hex(cellColour(img, 9, 12)), "#11111b", "open eye over body fill");
            compare(hex(cellColour(img, 2, 12)), "#f5c2e7", "left paw bean over body outline");
            compare(hex(cellColour(img, 29, 12)), "#f5c2e7", "right paw bean over body outline");
        }

        function test_areaAroundTheCatIsTransparent() {
            waitForRendering(canvas);
            const img = grabImage(canvas);
            compare(hex(cellColour(img, 0, 0)), "transparent");
            compare(hex(cellColour(img, 31, 0)), "transparent");
        }

        function test_crispEdgesAtAnyScale_data() {
            return [
                { tag: "100x75 (3.125 px cells)", w: 100, h: 75 },
                { tag: "333x250", w: 333, h: 250 },
                { tag: "wide 300x120", w: 300, h: 120 }
            ];
        }

        function test_crispEdgesAtAnyScale(data) {
            canvas.width = data.w;
            canvas.height = data.h;
            waitForRendering(canvas);
            const img = grabImage(canvas);
            for (let y = 0; y < data.h; y++)
                for (let x = 0; x < data.w; x++) {
                    const c = hex(img.pixel(x, y));
                    if (c !== "transparent" && mocha.indexOf(c) < 0)
                        fail(`blended pixel ${c} at ${x},${y}`);
                }
            // The desk band (grid rows 20-22) spans the whole art width: any seam between
            // cells would let the background show through it.
            const left = canvas.catX, right = canvas.catX + Math.round(32 * canvas.cell);
            const top = canvas.catY + Math.round(20 * canvas.cell);
            const bottom = canvas.catY + Math.round(23 * canvas.cell);
            for (let y = top; y < bottom; y++)
                for (let x = left; x < right; x++)
                    if (hex(img.pixel(x, y)) !== "#45475a")
                        fail(`seam in the desk at ${x},${y}: ${hex(img.pixel(x, y))}`);
        }

        function test_catKeepsItsAspectAndFitsTheWidget() {
            canvas.width = 300;
            canvas.height = 120;
            compare(canvas.cell, 5, "height limits the cell size");
            verify(canvas.catX >= 0 && canvas.catX + 32 * 5 <= 300);
            canvas.width = 64;
            canvas.height = 200;
            compare(canvas.cell, 2, "width limits the cell size");
        }
    }
}
