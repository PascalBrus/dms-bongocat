# dms-bongocat

A pixel cat on the DankMaterialShell desktop that drums its paws along with your typing, without ever knowing what you type. Terms: [`GLOSSARY.md`](GLOSSARY.md).

## Install

```
ln -s "$PWD/dmsBongocat" ~/.config/dms/plugins/dmsBongocat
dms ipc call plugin-scan scan
```

Then Settings → Desktop Widgets: add Bongo Cat, and turn on *Show on overlay* and *Click through* for it.

## Layout

- `dmsBongocat/`: the plugin. `PixelArt.js` there is a symlink to the generated `art/PixelArt.js`.
- `art/`: art source; `python3 art/pixel_cat.py` regenerates `art/PixelArt.js`.
- `tests/`: `tests/js/` (node, pure `.pragma library` logic), `tests/qml/` (Qt6 qmltestrunner; DMS and Quickshell imports come from `tests/qml/stubs/`).

## Tests

```
tests/run.sh          # all; or `tests/run.sh js` / `tests/run.sh qml`
```

Needs `node` and Qt6's `/usr/lib/qt6/bin/qmltestrunner` (override with `QMLTESTRUNNER=`).
