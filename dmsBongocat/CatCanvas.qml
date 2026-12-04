import QtQuick
import "PixelArt.js" as PixelArt
import "CatLook.js" as CatLook

// The pixel cat: art layers stacked on one canvas, each grid cell a plain Rectangle,
// scaled to fit this item with crisp pixel edges. Only QtQuick, so it runs in tests.
Item {
    id: root

    // Layer names to draw, bottom layer first (see CatLook.restPose()).
    property var layers: CatLook.restPose()
    // Colour for each colour role: { outline, fill, accent, desk }.
    property var colours: CatLook.mocha

    readonly property var art: PixelArt.art
    // Size of one grid cell in pixels: the largest that fits, keeping the art's aspect.
    readonly property real cell: Math.min(width / art.w, height / art.h)
    // Top-left of the cat, on whole pixels, centred in this item.
    readonly property int catX: Math.round((width - cell * art.w) / 2)
    readonly property int catY: Math.round((height - cell * art.h) / 2)

    Repeater {
        model: root.layers

        delegate: Item {
            id: layer
            required property string modelData
            required property int index
            readonly property var cells: CatLook.layerCells(root.art.layers[modelData] || [], root.colours)
            x: root.catX
            y: root.catY
            z: index

            Repeater {
                model: layer.cells

                delegate: Rectangle {
                    required property var modelData
                    readonly property var spanX: CatLook.cellSpan(modelData.x, root.cell)
                    readonly property var spanY: CatLook.cellSpan(modelData.y, root.cell)
                    x: spanX.start
                    y: spanY.start
                    width: spanX.size
                    height: spanY.size
                    color: modelData.color
                    antialiasing: false
                }
            }
        }
    }
}
