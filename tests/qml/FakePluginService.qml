import QtQuick

// The instance-scoped pluginService DMS hands a desktop widget's settings page
// (DesktopWidgetContent.qml): saves go to the instance config, then pluginDataChanged
// fires on the next event loop turn.
QtObject {
    property var store: ({})
    signal pluginDataChanged(string pluginId)

    function savePluginData(pluginId, key, value) {
        store[key] = value;
        Qt.callLater(() => pluginDataChanged(pluginId));
    }

    function loadPluginData(pluginId, key, defaultValue) {
        return store[key] !== undefined ? store[key] : defaultValue;
    }
}
