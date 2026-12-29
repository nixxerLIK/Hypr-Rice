// Столбики в панели (только музыка)
import QtQuick

Row {
    spacing: 2
    height: 18
    Repeater {
        model: 10
        Rectangle {
            required property int index
            anchors.bottom: parent.bottom
            width: 3
            radius: 1.5
            height: Math.max(3, Saver.active ? 0 : (Audio.values[index * 2] ?? 0) / 100 * 18)
            color: "#ffffff"
        }
    }
}
