// Строка караоке: тусклый текст, поверх него заливается белый
import QtQuick

Item {
    id: root
    property string line: ""
    property real progress: 0
    property real maxWidth: 260
    property int size: 13

    width: Math.min(back.implicitWidth, maxWidth)
    height: back.implicitHeight
    clip: true

    Item {
        // длинная строка сама едет за поющимся местом
        x: -Math.max(0, Math.min(back.implicitWidth - root.width, back.implicitWidth * root.progress - root.width / 2))
        Text {
            id: back
            text: root.line
            textFormat: Text.PlainText
            color: "#66ffffff"
            font.family: "JetBrainsMono Nerd Font"
            font.pixelSize: root.size
            font.bold: true
        }
        Item {
            width: back.implicitWidth * root.progress
            height: back.implicitHeight
            clip: true
            Text { text: back.text; textFormat: Text.PlainText; font: back.font; color: "#ffffff" }
        }
    }
}
