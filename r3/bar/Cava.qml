// Визуализатор: читает числа из cava и рисует столбики
import Quickshell
import Quickshell.Io
import QtQuick

Row {
    id: root
    property var values: []
    spacing: 2
    height: 18

    Process {
        running: !Saver.active
        command: ["cava", "-p", Quickshell.shellPath("cava.conf")]
        stdout: SplitParser {
            onRead: line => root.values = line.split(";").slice(0, 10).map(Number)
        }
    }

    Repeater {
        model: 10
        Rectangle {
            required property int index
            anchors.bottom: parent.bottom
            width: 3
            radius: 1.5
            height: Math.max(3, (root.values[index] ?? 0) / 100 * root.height)
            color: "#ffffff"
        }
    }
}
