// Всплывающие уведомления. Клик убирает
import Quickshell
import Quickshell.Wayland
import QtQuick

PanelWindow {
    anchors { top: true; right: true }
    margins { top: 8; right: 8 }
    exclusiveZone: 0
    implicitWidth: 340
    implicitHeight: 560
    color: "transparent"
    WlrLayershell.layer: WlrLayer.Overlay
    mask: Region { item: hit }          // пустое место пропускает клики
    visible: Notifs.popups.length > 0 || linger.running

    // даём последней карточке доиграть анимацию
    Timer { id: linger; interval: 350 }
    Connections { target: Notifs; function onPopupsChanged() { linger.restart() } }

    Item { id: hit; width: parent.width; height: Math.min(list.contentHeight, parent.height) }
    CardList {
        id: list
        anchors.fill: parent
        items: Notifs.popups
        clickHides: true
    }
}
