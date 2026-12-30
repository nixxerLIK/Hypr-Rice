// Bluetooth внутри центра управления: динамики и остальные устройства
import Quickshell.Io
import Quickshell.Bluetooth
import QtQuick

Column {
    id: root
    signal back()
    property int tab: 0
    property string status: ""
    readonly property var adapter: Bluetooth.defaultAdapter
    // наушники и колонки BlueZ помечает значком audio-*
    readonly property var shown: Bluetooth.devices.values
        .filter(d => (d.icon.startsWith("audio") ? 0 : 1) === tab)
        .filter(d => d.paired || d.connected || d.deviceName !== "")   // безымянные прячем
        .sort((a, b) => b.connected - a.connected || b.paired - a.paired || a.name.localeCompare(b.name))
    width: 320
    spacing: 8

    function glyph(icon) {
        if (icon.startsWith("audio")) return "\uf025"
        if (icon.startsWith("phone")) return "\uf10b"
        if (icon.startsWith("computer")) return "\uf109"
        if (icon.startsWith("video")) return "\uf26c"
        if (icon.startsWith("input-gaming")) return "\uf11b"
        if (icon.startsWith("input-mouse")) return "\uf245"
        if (icon.startsWith("input")) return "\uf11c"
        return "\uf293"
    }
    function press(d) {
        status = ""
        if (d.connected) d.disconnect()
        else if (d.paired) d.connect()
        else if (!pairing.running) {
            status = "Сопрягаю с " + d.name + "…"
            pairing.command = ["sh", "-c",
                "bluetoothctl --agent NoInputNoOutput pair \"$1\" && bluetoothctl trust \"$1\" && bluetoothctl connect \"$1\"",
                "sh", d.address]
            pairing.running = true
        }
    }

    Process {
        id: pairing
        onExited: code => root.status = code === 0 ? "" : "Не получилось. Переведи устройство в режим сопряжения"
    }

    Item {
        width: parent.width
        height: 24
        Label {
            text: "\uf053  Bluetooth"
            font.pixelSize: 15
            font.bold: true
            MouseArea { anchors.fill: parent; anchors.margins: -8; onClicked: root.back() }
        }
        Label {
            anchors.right: parent.right
            text: root.adapter?.enabled ? "включён" : "выключен"
            MouseArea { anchors.fill: parent; anchors.margins: -10; onClicked: if (root.adapter) root.adapter.enabled = !root.adapter.enabled }
        }
    }

    Row {
        spacing: 8
        Repeater {
            model: ["\uf025  Динамики", "\uf10b  Устройства"]
            Rectangle {
                required property string modelData
                required property int index
                width: 156
                height: 32
                radius: 16
                color: root.tab === index ? "#66ffffff" : "#22ffffff"
                Label { anchors.centerIn: parent; text: parent.modelData }
                MouseArea { anchors.fill: parent; onClicked: root.tab = parent.index }
            }
        }
    }

    Label {
        width: parent.width
        wrapMode: Text.Wrap
        textFormat: Text.PlainText
        font.pixelSize: 11
        text: root.status || (!root.adapter?.enabled ? "Включи Bluetooth" : root.adapter.discovering ? "Ищу устройства…" : "")
        visible: text !== ""
    }

    ListView {
        width: parent.width
        height: Math.min(contentHeight, 300)
        clip: true
        spacing: 4
        model: root.shown

        delegate: Rectangle {
            id: row
            required property var modelData
            width: ListView.view.width
            height: 46
            radius: 14
            color: modelData.connected ? "#55ffffff" : over.hovered ? "#3affffff" : "#22ffffff"
            HoverHandler { id: over; cursorShape: Qt.PointingHandCursor }
            TapHandler { onTapped: root.press(row.modelData) }

            Label { x: 14; anchors.verticalCenter: parent.verticalCenter; text: root.glyph(row.modelData.icon); font.pixelSize: 17 }
            Column {
                x: 44
                anchors.verticalCenter: parent.verticalCenter
                Label { width: 220; elide: Text.ElideRight; textFormat: Text.PlainText; text: row.modelData.name; font.bold: row.modelData.connected }
                Label {
                    font.pixelSize: 10
                    opacity: 0.75
                    text: row.modelData.connected
                          ? "подключено" + (row.modelData.batteryAvailable ? " · " + Math.round(row.modelData.battery * 100) + "%" : "")
                          : row.modelData.paired ? "сопряжено, нажми для подключения" : "новое, нажми для сопряжения"
                }
            }
            // забыть сопряжённое устройство
            Label {
                anchors.right: parent.right
                anchors.rightMargin: 14
                anchors.verticalCenter: parent.verticalCenter
                visible: row.modelData.paired && over.hovered
                text: "\uf1f8"
                MouseArea { anchors.fill: parent; anchors.margins: -9; onClicked: row.modelData.forget() }
            }
        }
    }
}
