// Started by lock.sh: turns the displays off after a minute idle at the lock
// screen, and quits once the screen is unlocked. Input turns them back on (niri).
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland

ShellRoot {
    IdleMonitor {
        timeout: 60
        // A locked screen has nothing to stay awake for, and a leaked app inhibit
        // would otherwise keep it on all night.
        respectInhibitors: false
        onIsIdleChanged: if (isIdle) Quickshell.execDetached(["niri", "msg", "action", "power-off-monitors"])
    }

    Process {
        id: lockCheck
        command: ["dms", "ipc", "call", "lock", "isLocked"]
        stdout: StdioCollector {
            onStreamFinished: if (text.trim() !== "true") Qt.quit()
        }
    }

    Timer {
        interval: 2000
        running: true
        repeat: true
        onTriggered: lockCheck.running = true
    }
}
