pragma Singleton
import QtQuick

// Test-only: what each faked command prints and exits with, and the commands that were run.
QtObject {
    // { "hyprctl -j monitors": "<json>" }; commands not listed print "".
    property var outputs: ({})
    // { "<command line>": exitCode }; commands not listed exit 0.
    property var exitCodes: ({})
    property var ran: []
    // Commands started with Quickshell.execDetached.
    property var detached: []

    function run(command) {
        const line = command.join(" ");
        ran = ran.concat([line]);
        return outputs[line] ?? "";
    }

    function exitCode(command) {
        return exitCodes[command.join(" ")] ?? 0;
    }

    function reset() {
        outputs = {};
        exitCodes = {};
        ran = [];
        detached = [];
    }
}
