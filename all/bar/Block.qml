// Стеклянная пилюля: общий вид всех блоков
import QtQuick

Rectangle {
    id: block
    default property alias content: row.data

    height: Config.s.barHeight
    width: row.implicitWidth + 28
    radius: height / 2
    color: "transparent"
    Skin {  }

    Glow { anchors.fill: parent; radius: block.radius }
    Row {
        id: row
        anchors.centerIn: parent
        spacing: 14
    }
}
