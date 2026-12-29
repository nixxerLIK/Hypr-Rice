// Вторая страница островка: уведомления слева, система справа
import Quickshell.Io
import Quickshell.Services.UPower
import QtQuick

Item {
    id: root
    property real cpu: 0
    property real ram: 0
    property real disk: 0
    property var last: [0, 0]
    implicitWidth: 636
    implicitHeight: 316

    Process {
        id: proc
        command: ["sh", "-c", "head -n1 /proc/stat; grep -E '^(MemTotal|MemAvailable)' /proc/meminfo; df --output=pcent / | tail -n1"]
        stdout: StdioCollector {
            onStreamFinished: {
                const l = text.split("\n")
                const c = l[0].trim().split(/\s+/).slice(1, 9).map(Number)
                const total = c.reduce((a, b) => a + b, 0), idle = c[3] + c[4]
                const dt = total - root.last[0]
                if (dt > 0) root.cpu = 1 - (idle - root.last[1]) / dt
                root.last = [total, idle]
                const kb = s => Number(s.replace(/\D/g, ""))
                root.ram = 1 - kb(l[2]) / kb(l[1])
                root.disk = parseInt(l[3]) / 100
            }
        }
    }
    Timer { interval: 2000; running: root.visible; repeat: true; triggeredOnStart: true; onTriggered: proc.running = true }

    component Meter: Column {
        property string title
        property real value
        width: 250
        spacing: 4
        Label { text: parent.title + "  " + Math.round(parent.value * 100) + "%" }
        Rectangle {
            width: parent.width; height: 8; radius: 4; color: "#33ffffff"
            Rectangle { width: parent.width * Math.max(0, Math.min(1, parent.parent.value)); height: 8; radius: 4; color: Config.s.border }
        }
    }

    Item {
        width: 366
        height: parent.height
        Label { text: "Уведомления"; font.bold: true; font.pixelSize: 15 }
        Label {
            anchors.right: parent.right
            text: "очистить"
            MouseArea { anchors.fill: parent; anchors.margins: -8; onClicked: Notifs.clear() }
        }
        Label { anchors.centerIn: parent; visible: Notifs.history.length === 0; text: "Пока пусто"; opacity: 0.6 }
        CardList {
            anchors.fill: parent
            anchors.topMargin: 30
            items: Notifs.history
        }
    }

    Column {
        anchors.right: parent.right
        width: 250
        spacing: 14
        Label { text: "Система"; font.bold: true; font.pixelSize: 15 }
        Meter { title: "Процессор"; value: root.cpu }
        Meter { title: "Память"; value: root.ram }
        Meter { title: "Диск"; value: root.disk }
        Meter { visible: UPower.displayDevice.isLaptopBattery; title: "Батарея"; value: UPower.displayDevice.percentage }
        Rectangle {
            width: 250; height: 44; radius: 16
            color: Saver.active ? Config.s.border : "#22ffffff"
            Label { anchors.centerIn: parent; text: "\uf06c  Экономия заряда"; color: Saver.active ? "#16161c" : "#ffffff" }
            MouseArea { anchors.fill: parent; onClicked: Saver.set(!Saver.active) }
        }
    }
}
