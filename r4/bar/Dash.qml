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
    implicitWidth: 372
    implicitHeight: 256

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

    component Meter: Rectangle {
        property string title
        property real value
        width: 87
        height: 40
        radius: 12
        color: "#22ffffff"
        Rectangle { x: 8; y: 31; width: (parent.width - 16) * Math.max(0, Math.min(1, parent.value)); height: 3; radius: 2; color: Config.s.border }
        Label { anchors.horizontalCenter: parent.horizontalCenter; y: 8; font.pixelSize: 11; text: parent.title + " " + Math.round(parent.value * 100) + "%" }
    }

    Column {
        anchors.fill: parent
        spacing: 8
        Row {
            spacing: 8
            Meter { title: "ЦП"; value: root.cpu }
            Meter { title: "ОЗУ"; value: root.ram }
            Meter { title: "SSD"; value: root.disk }
            Meter { title: "\uf240"; value: UPower.displayDevice.percentage }
        }
        Item {
            width: parent.width
            height: 24
            Label { anchors.verticalCenter: parent.verticalCenter; text: "Уведомления"; font.bold: true }
            Row {
                anchors.right: parent.right
                spacing: 14
                Label {
                    text: "\uf06c экономия"
                    color: Saver.active ? Config.s.border : "#ffffff"
                    MouseArea { anchors.fill: parent; anchors.margins: -6; onClicked: Saver.set(!Saver.active) }
                }
                Label { text: "очистить"; MouseArea { anchors.fill: parent; anchors.margins: -6; onClicked: Notifs.clear() } }
            }
        }
        Item {
            width: parent.width
            height: parent.height - 80
            Label { anchors.centerIn: parent; visible: Notifs.history.length === 0; text: "Пока пусто"; opacity: 0.6 }
            CardList { anchors.fill: parent; items: Notifs.history }
        }
    }
}
