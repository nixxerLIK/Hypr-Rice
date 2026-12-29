// Экономия заряда: сама включается на 20% без зарядки
pragma Singleton
import Quickshell
import Quickshell.Services.UPower
import QtQuick

Singleton {
    id: root
    property bool active: false
    readonly property real level: UPower.displayDevice.percentage
    readonly property bool low: UPower.onBattery && level > 0 && level <= 0.20    // порог 20%
    onLowChanged: set(low)
    function start() { if (low) set(true) }

    function set(on) {
        if (on === active) return
        active = on
        const effects = "hyprctl eval 'hl.config({ animations = { enabled = " + !on
            + " }, decoration = { blur = { enabled = " + !on + " }, shadow = { enabled = " + !on + " } } })'; "
        const power = on
            ? "brightnessctl -s set 30%; powerprofilesctl set power-saver; "
            : "brightnessctl -r; powerprofilesctl set balanced; "
        Quickshell.execDetached(["sh", "-c", effects + power
            + "notify-send 'Батарея' '" + (on ? "Экономия заряда включена" : "Экономия заряда выключена") + "'"])
    }
}
