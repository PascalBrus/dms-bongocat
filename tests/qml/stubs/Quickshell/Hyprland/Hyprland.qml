pragma Singleton
import QtQuick

// Quickshell's Hyprland singleton, only the socket2 stream. Tests emit
// rawEvent({ name, data }) for a socket2 line `name>>data`.
QtObject {
    signal rawEvent(var event)
}
