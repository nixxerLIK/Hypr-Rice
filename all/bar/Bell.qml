// Колокольчик в панели со счётчиком новых
import QtQuick

Label {
    text: "\uf0f3" + (Notifs.unread > 0 ? "  " + Notifs.unread : "")

    MouseArea {
        anchors.fill: parent
        anchors.margins: -6
        onClicked: Notifs.toggle()
    }
}
