// Батарея: значок по уровню, цвет по остатку, анимация при зарядке
import Quickshell.Services.UPower
import QtQuick

Label {
    id: root
    readonly property var icons: ["\uf244", "\uf243", "\uf242", "\uf241", "\uf240"]
    readonly property real level: UPower.displayDevice.percentage
    readonly property bool charging: !UPower.onBattery && level < 0.99
    readonly property int step: Math.round(level * 4)
    property int frame: 0

    visible: UPower.displayDevice.isLaptopBattery
    text: (charging ? "\uf0e7 " + icons[Math.min(4, step + frame % (5 - step))] : icons[step]) + "  " + Math.round(level * 100) + "%"
    color: charging ? "#8dffa8" : level <= 0.2 ? "#ff7b7b" : level <= 0.35 ? "#ffd479" : "#ffffff"

    Timer { interval: 600; running: root.charging; repeat: true; onTriggered: root.frame++ }
}
