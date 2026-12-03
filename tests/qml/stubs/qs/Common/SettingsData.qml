pragma Singleton
import QtQuick

QtObject {
    // DMS default displayNameMode "system": the screen's connector name.
    function getScreenDisplayName(screen) {
        return screen ? screen.name : "";
    }
}
