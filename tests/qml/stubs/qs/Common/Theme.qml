pragma Singleton
import QtQuick

// DMS 2.1.2 defaults.
QtObject {
    // Bound to SessionData.isLightMode in DMS; tests set it directly.
    property bool isLightMode: false
    property color primary: "#d0bcff"
    // Follows the DMS theme; tests set it directly.
    property color surfaceContainer: "#211f26"
    property real cornerRadius: 12
    property real spacingS: 8
    property real spacingM: 12
    property real fontSizeSmall: 12
    property color surfaceText: "#e3e3e3"
    property color surfaceVariantText: "#c4c7c5"
}
