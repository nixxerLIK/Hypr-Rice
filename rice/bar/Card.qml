// Одно уведомление: одинаковое и во всплывашке, и в меню
import Quickshell.Widgets
import QtQuick

Rectangle {
    id: card
    required property var item
    height: texts.implicitHeight + 22
    radius: 18
    color: Config.menuFill
    border.color: Config.s.border
    border.width: 1.5

    Column {
        id: texts
        x: 14
        y: 11
        width: card.width - 28 - (pic.visible ? 46 : 0)
        spacing: 3

        Row {
            spacing: 6
            IconImage { implicitSize: 16; source: card.item.icon }
            Label { text: card.item.app + "  " + card.item.time + (card.item.count > 1 ? "  · всего " + card.item.count : ""); textFormat: Text.PlainText; font.pixelSize: 11 }
        }
        Label {
            width: parent.width
            text: card.item.title
            textFormat: Text.PlainText
            elide: Text.ElideRight
            font.bold: true
        }
        Label {
            width: parent.width
            visible: text !== ""
            text: card.item.body
            textFormat: Text.PlainText
            wrapMode: Text.Wrap
            maximumLineCount: 3
            elide: Text.ElideRight
            font.pixelSize: 12
        }
    }

    // картинка из уведомления (например, аватарка собеседника)
    ClippingRectangle {
        id: pic
        visible: card.item.image !== ""
        anchors.right: parent.right
        anchors.rightMargin: 12
        anchors.verticalCenter: parent.verticalCenter
        width: 36
        height: 36
        radius: 18
        color: "transparent"
        Image { anchors.fill: parent; source: card.item.image; fillMode: Image.PreserveAspectCrop }
    }
}
