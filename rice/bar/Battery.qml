// Заряд батареи
import Quickshell.Services.UPower
import QtQuick

Label {
    visible: UPower.displayDevice.isLaptopBattery
    text: "\uf240  " + Math.round(UPower.displayDevice.percentage * 100) + "%"
}
