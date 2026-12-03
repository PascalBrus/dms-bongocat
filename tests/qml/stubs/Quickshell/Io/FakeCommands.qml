pragma Singleton
import QtQuick

// Test-only: what each faked command prints, and the commands that were run.
QtObject {
    // { "hyprctl -j monitors": "<json>" }
    property var outputs: ({})
    property var ran: []

    function run(command) {
        const line = command.join(" ");
        ran = ran.concat([line]);
        return outputs[line] ?? "";
    }

    function reset() {
        outputs = {};
        ran = [];
    }
}
