import QtQuick

// DMS lays the settings controls out in a column. Mirrors PluginSettings.qml's storage
// plumbing: controls find this page by its saveValue/loadValue, and every
// pluginDataChanged reloads each child that has a loadValue().
Column {
    id: root
    required property string pluginId
    property var pluginService: null

    signal settingChanged

    function saveValue(key, value) {
        if (!pluginService)
            return;
        pluginService.savePluginData(pluginId, key, value);
        settingChanged();
    }

    function loadValue(key, defaultValue) {
        if (pluginService)
            return pluginService.loadPluginData(pluginId, key, defaultValue);
        return defaultValue;
    }

    function reloadChildValues() {
        for (let i = 0; i < children.length; i++)
            if (children[i].loadValue)
                children[i].loadValue();
    }

    onPluginServiceChanged: if (pluginService) reloadChildValues()

    Connections {
        target: root.pluginService
        enabled: root.pluginService !== null
        function onPluginDataChanged(changedPluginId) {
            if (changedPluginId === root.pluginId)
                root.reloadChildValues();
        }
    }
}
