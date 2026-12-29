// Лапка: включает и выключает фембой-режим
import QtQuick

Label {
    text: "\uf1b0"
    color: Femboy.on ? "#d6ecff" : "#ffffff"
    MouseArea { anchors.fill: parent; anchors.margins: -8; onClicked: Femboy.toggle() }
}
