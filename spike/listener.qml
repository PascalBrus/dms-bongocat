// THROWAWAY: minimal Quickshell listener via Hyprland.rawEvent
import QtQuick
import Quickshell
import Quickshell.Hyprland
ShellRoot {
  Connections {
    target: Hyprland
    function onRawEvent(e) {
      if (e.name === "custom" && e.data.startsWith("bongocat,"))
        console.log("QML", (Date.now()/1000).toFixed(3), e.data.split(",").slice(1,3).join(" "))
    }
  }
}
