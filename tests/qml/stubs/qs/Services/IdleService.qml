pragma Singleton
import QtQuick

// DMS IdleService: only the lock state (set inside DMS's lock(), before the lock surface).
QtObject {
    property bool isShellLocked: false
}
