// Температура процессора
import Quickshell.Io
import QtQuick

Label {
    id: root
    property int temp: 0
    visible: temp > 0
    text: "\uf2c9 " + temp + "°"
    color: temp >= 80 ? "#ffb3b3" : "#ffffff"

    Process {
        id: proc
        command: ["sh", "-c", "for h in /sys/class/hwmon/hwmon*; do case $(cat $h/name) in coretemp|k10temp|zenpower) cat $h/temp1_input; exit;; esac; done; cat /sys/class/thermal/thermal_zone0/temp"]
        stdout: StdioCollector { onStreamFinished: root.temp = Math.round(Number(text.trim()) / 1000) || 0 }
    }
    Timer { interval: 5000; running: true; repeat: true; triggeredOnStart: true; onTriggered: proc.running = true }
}
