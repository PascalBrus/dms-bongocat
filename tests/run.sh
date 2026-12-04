#!/usr/bin/env bash
# Runs every test: pure JS logic in node, the Hyprland hook in Lua 5.5 with a mock `hl`,
# QML components in Qt6 qmltestrunner (offscreen).
#   tests/run.sh          all tests
#   tests/run.sh js       node only
#   tests/run.sh lua      Lua hook only
#   tests/run.sh qml      QML only
# QML tests import the plugin's DMS/Quickshell dependencies from tests/qml/stubs: small
# stand-ins mirroring only the API the plugin uses (DMS 2.1.2, Quickshell 0.3.2).
set -euo pipefail
cd "$(dirname "$0")/.."

# /usr/bin/qmltestrunner is Qt5 and silently fails on Qt6 QML.
QMLTESTRUNNER=${QMLTESTRUNNER:-/usr/lib/qt6/bin/qmltestrunner}
what=${1:-all}

if [[ $what == all || $what == js ]]; then
    node --test tests/js/
fi
if [[ $what == all || $what == lua ]]; then
    # Hyprland 0.57 embeds Lua 5.5.
    ${LUA:-lua} tests/lua/test_bongocat.lua
fi
if [[ $what == all || $what == qml ]]; then
    QT_QPA_PLATFORM=offscreen "$QMLTESTRUNNER" -import tests/qml/stubs -input tests/qml
fi
