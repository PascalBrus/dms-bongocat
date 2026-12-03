import QtQuick

// Runs nothing: answers from FakeCommands on the next event loop turn, like a quick process,
// or never for a command listed in FakeCommands.silent.
QtObject {
    id: proc
    property var command: []
    property bool running: false
    property var stdout: null
    signal exited(int exitCode, int exitStatus)

    onRunningChanged: if (running) Qt.callLater(finish)

    function finish() {
        if (FakeCommands.silent.indexOf(command.join(" ")) !== -1)
            return;
        const text = FakeCommands.run(command);
        if (stdout) {
            stdout.text = text;
            stdout.streamFinished();
        }
        running = false;
        exited(FakeCommands.exitCode(command), 0);
    }
}
