pragma Singleton
import QtQuick

// DMS ToastService: records error toasts instead of showing them.
QtObject {
    property var errors: []

    function showError(message, details, command, category) {
        errors = errors.concat([message]);
    }
}
