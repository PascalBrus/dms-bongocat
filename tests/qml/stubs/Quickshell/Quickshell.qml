pragma Singleton
import QtQuick
import Quickshell.Io

// Quickshell's Quickshell singleton, only execDetached: records the command, runs nothing.
QtObject {
    function execDetached(command) {
        FakeCommands.detached = FakeCommands.detached.concat([command.join(" ")]);
    }
}
