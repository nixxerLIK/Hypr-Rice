// Кнопка в панели открывает меню выключения
import Quickshell
import QtQuick

Label {
    text: "\uf011"

    MouseArea {
        anchors.fill: parent
        anchors.margins: -6
        onClicked: Quickshell.execDetached(["qs", "-n", "-p", Quickshell.env("HOME") + "/.config/quickshell/power"])
    }
}
