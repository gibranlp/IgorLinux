import QtQuick
import Quickshell
import Quickshell.Io

Scope {
    id: root

    required property list<string> command
    property var pending: null
    property var current: null
    signal allowed(var notification)
    signal rejected(var notification)

    function check(notification): void {
        if (pending && pending !== current && pending !== notification)
            pending.expire();
        notification.tracked = true;
        pending = notification;
        if (!scheduleCheck.running)
            scheduleCheck.exec(root.command);
    }

    function clear(): void {
        pending = null;
        current = null;
    }

    Process {
        id: scheduleCheck
        onExited: (code, status) => {
            const notification = root.pending;
            root.pending = null;
            if (status === 0 && code === 0) {
                if (notification) {
                    root.current = notification;
                    root.allowed(notification);
                }
            } else {
                if (root.current?.tracked) {
                    root.rejected(root.current);
                    root.current.expire();
                }
                if (notification && notification !== root.current)
                    notification.expire();
                root.current = null;
            }
        }
    }

    Timer {
        interval: 2000
        repeat: true
        running: root.current?.tracked === true
        onTriggered: {
            if (!scheduleCheck.running)
                scheduleCheck.exec(root.command);
        }
    }
}
