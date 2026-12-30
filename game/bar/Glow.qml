// Мягкое неоновое свечение вокруг обводки
import QtQuick

Item {
    id: root
    property real radius: 0
    z: -1
    visible: Config.s.glow && !Config.s.game
    Repeater {
        model: 5
        Rectangle {
            required property int index
            anchors.fill: parent
            anchors.margins: -index - 1
            radius: root.radius + index + 1
            color: "transparent"
            border.width: 1
            border.color: Config.s.border
            opacity: 0.55 - index * 0.11
        }
    }
}
