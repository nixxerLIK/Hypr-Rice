// Один cava на всех: столбики, пульс и волна. Слушает только музыку из браузера и mpv
pragma Singleton
import Quickshell
import Quickshell.Io
import QtQuick

Singleton {
    id: root
    property var values: []
    readonly property real bass: ((values[0] ?? 0) + (values[1] ?? 0) + (values[2] ?? 0)) / 300

    Process {
        running: !Saver.active && !Config.s.game
        onRunningChanged: if (!running) root.values = []
        command: ["sh", Quickshell.shellPath("musictap.sh")]
        stdout: SplitParser { onRead: line => root.values = line.split(";").slice(0, 24).map(Number) }
    }
}
