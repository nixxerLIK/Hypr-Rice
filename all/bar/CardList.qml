// Список карточек с плавным появлением и исчезновением
import Quickshell
import QtQuick

ListView {
    id: view
    property var items: []
    property bool clickHides: false

    spacing: 8
    clip: true
    model: ScriptModel { values: view.items }   // не пересоздаёт старые карточки

    delegate: Card {
        required property var modelData
        item: modelData
        width: view.width
        MouseArea { anchors.fill: parent; enabled: view.clickHides; onClicked: Notifs.hide(parent.item) }
    }

    add: Transition {
        NumberAnimation { property: "opacity"; from: 0; to: 1; duration: 250 }
        NumberAnimation { property: "x"; from: 80; to: 0; duration: 300; easing.type: Easing.OutCubic }
    }
    remove: Transition {
        NumberAnimation { property: "opacity"; to: 0; duration: 220 }
        NumberAnimation { property: "x"; to: 360; duration: 250; easing.type: Easing.InCubic }
    }
    displaced: Transition {
        NumberAnimation { property: "y"; duration: 220; easing.type: Easing.OutCubic }
        NumberAnimation { properties: "opacity"; to: 1 }
        NumberAnimation { properties: "x"; to: 0 }
    }
}
