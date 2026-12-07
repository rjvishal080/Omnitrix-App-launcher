import Quickshell
import Quickshell.Io
import QtQuick

ShellRoot {
    Launcher { id: launcher }

    IpcHandler {
        target: "omnitrix"
        function toggle(): void { launcher.shown = !launcher.shown }
        function open(): void { launcher.shown = true }
        function close(): void { launcher.shown = false }
    }
}
