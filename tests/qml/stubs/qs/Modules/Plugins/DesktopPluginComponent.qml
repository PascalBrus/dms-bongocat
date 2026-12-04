import QtQuick

// Properties DMS injects into a desktop widget (DesktopWidgetContent.qml), without the
// settings plumbing.
Item {
    property var pluginService: null
    property string pluginId: ""
    property string instanceId: ""
    property var instanceData: null
    property bool lockScreen: false

    property real widgetWidth: 200
    property real widgetHeight: 200
    property real minWidth: 100
    property real minHeight: 100

    property var requestResize: null
    property var clearResize: null

    readonly property var instanceConfig: instanceData?.config ?? {}
    property var pluginData: instanceConfig
}
