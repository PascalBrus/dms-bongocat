pragma Singleton
import QtQuick

// DMS session data: saved desktop widget positions per instance and screen key.
QtObject {
    property var desktopWidgetInstancePositions: ({})

    // Same merge as DMS: keys set to undefined are removed.
    function updateDesktopWidgetInstancePosition(instanceId, screenKey, positionUpdates) {
        const updated = JSON.parse(JSON.stringify(desktopWidgetInstancePositions));
        if (!updated[instanceId])
            updated[instanceId] = {};
        const merged = Object.assign({}, updated[instanceId][screenKey] || {}, positionUpdates);
        for (const key in merged)
            if (merged[key] === undefined)
                delete merged[key];
        updated[instanceId][screenKey] = merged;
        desktopWidgetInstancePositions = updated;
    }
}
