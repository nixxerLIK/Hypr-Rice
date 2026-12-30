// Кнопка центра управления
import QtQuick

Label {
    text: "\uf1de"
    MouseArea { anchors.fill: parent; anchors.margins: -8; onClicked: Ui.toggleControl() }
}
