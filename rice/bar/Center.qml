// Меню уведомлений. Клик мимо него закрывает
import Quickshell
import QtQuick

PanelWindow {
    anchors { top: true; bottom: true; left: true; right: true }
    exclusiveZone: 0
    color: "transparent"
    visible: Notifs.open || panel.opacity > 0

    MouseArea { anchors.fill: parent; onClicked: Notifs.open = false }

    Rectangle {
        id: panel
        anchors.right: parent.right
        anchors.rightMargin: 8
        y: Notifs.open ? 8 : -12
        width: 360
        height: 460
        radius: 18
        color: Config.menuFill
        border.color: Config.s.border
        border.width: 1.5
        opacity: Notifs.open ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: 200 } }
        Behavior on y { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }

        MouseArea { anchors.fill: parent }   // клики внутри меню не закрывают

        Label { x: 16; y: 14; text: "Уведомления"; font.bold: true; font.pixelSize: 15 }
        Label {
            anchors.right: parent.right
            anchors.rightMargin: 16
            y: 16
            text: "очистить"
            MouseArea { anchors.fill: parent; anchors.margins: -8; onClicked: Notifs.clear() }
        }
        Label { anchors.centerIn: parent; visible: Notifs.history.length === 0; text: "Пока пусто" }
        CardList {
            anchors.fill: parent
            anchors.margins: 10
            anchors.topMargin: 46
            items: Notifs.history
        }
    }
}
