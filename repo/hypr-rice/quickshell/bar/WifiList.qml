// Список сетей внутри центра управления
import Quickshell.Io
import QtQuick

Column {
    id: root
    signal back()
    property var nets: []
    property var saved: []
    property string asking: ""      // для какой сети сейчас вводим пароль
    property string status: ""
    property string target: ""
    property bool fresh: false      // сеть новая, профиля ещё не было
    width: 320
    spacing: 6

    function refresh() {
        status = "Ищу сети…"
        known.running = true
        scan.running = true
    }
    function connectTo(ssid, password) {
        if (join.running) return
        target = ssid
        fresh = !saved.includes(ssid)
        asking = ""
        status = "Подключаюсь к " + ssid + "…"
        // команда передаётся списком, а не строкой: имя сети не выполнится как код
        join.command = !fresh && !password ? ["nmcli", "connection", "up", "id", ssid]
            : password ? ["nmcli", "device", "wifi", "connect", ssid, "password", password]
            : ["nmcli", "device", "wifi", "connect", ssid]
        join.running = true
    }

    Process {
        id: known
        command: ["nmcli", "--escape", "no", "-t", "-f", "NAME", "connection", "show"]
        stdout: StdioCollector { onStreamFinished: root.saved = text.split("\n") }
    }
    Process {
        id: scan
        command: ["sh", "-c", "LC_ALL=C nmcli --escape no -t -f IN-USE,SIGNAL,SECURITY,SSID device wifi list --rescan auto"]
        stdout: StdioCollector {
            onStreamFinished: {
                const found = {}
                for (const line of text.split("\n")) {
                    const p = line.split(":")
                    const ssid = p.slice(3).join(":")
                    if (!ssid) continue
                    const net = { ssid: ssid, active: p[0] === "*", signal: Number(p[1]), locked: p[2] !== "" }
                    const old = found[ssid]
                    if (!old || net.active || (!old.active && net.signal > old.signal)) found[ssid] = net
                }
                root.nets = Object.values(found).sort((a, b) => b.active - a.active || b.signal - a.signal)
                root.status = ""
            }
        }
    }
    Process {
        id: join
        onExited: code => {
            if (code === 0) { root.refresh(); return }
            // не вышло: убираем неудачный профиль, чтобы спросить пароль заново
            if (root.fresh) Qt.callLater(() => { drop.command = ["nmcli", "connection", "delete", "id", root.target]; drop.running = true })
            else root.asking = root.target
            root.status = "Не получилось подключиться. Проверь пароль"
        }
    }
    Process { id: drop }

    Item {
        width: parent.width
        height: 24
        Label {
            text: "\uf053  Wi-Fi сети"
            font.pixelSize: 15
            font.bold: true
            MouseArea { anchors.fill: parent; anchors.margins: -8; onClicked: { root.asking = ""; root.back() } }
        }
        Label {
            anchors.right: parent.right
            text: "\uf021"
            MouseArea { anchors.fill: parent; anchors.margins: -10; onClicked: root.refresh() }
        }
    }
    Label { visible: text !== ""; width: parent.width; wrapMode: Text.Wrap; text: root.status; textFormat: Text.PlainText; font.pixelSize: 11 }

    ListView {
        width: parent.width
        height: Math.min(contentHeight, 320)
        clip: true
        spacing: 4
        model: root.nets

        delegate: Rectangle {
            id: row
            required property var modelData
            readonly property bool open: root.asking === modelData.ssid
            width: ListView.view.width
            height: open ? 82 : 40
            radius: 14
            color: modelData.active ? "#55ffffff" : over.hovered ? "#3affffff" : "#22ffffff"
            HoverHandler { id: over }

            MouseArea {
                width: parent.width
                height: 40
                cursorShape: Qt.PointingHandCursor
                onClicked: {
                    const n = row.modelData
                    if (n.active) return
                    if (n.locked && !root.saved.includes(n.ssid)) root.asking = row.open ? "" : n.ssid
                    else root.connectTo(n.ssid, "")
                }
            }
            Label { x: 12; y: 12; width: 220; elide: Text.ElideRight; textFormat: Text.PlainText; text: row.modelData.ssid; font.bold: row.modelData.active }
            Label {
                anchors.right: parent.right
                anchors.rightMargin: 12
                y: 12
                text: (row.modelData.active ? "✓  " : row.modelData.locked ? "\uf023  " : "") + row.modelData.signal + "%"
            }
            Rectangle {
                visible: row.open
                x: 8; y: 42; width: parent.width - 16; height: 32; radius: 16
                color: "#44000000"
                TextInput {
                    id: pass
                    anchors.fill: parent
                    anchors.leftMargin: 14
                    anchors.rightMargin: 14
                    verticalAlignment: Text.AlignVCenter
                    echoMode: TextInput.Password
                    color: "#ffffff"
                    clip: true
                    focus: row.open
                    onAccepted: if (text) root.connectTo(row.modelData.ssid, text)
                }
                Label { anchors.centerIn: parent; visible: pass.text === ""; text: "Пароль и Enter"; opacity: 0.6; font.pixelSize: 11 }
            }
        }
    }
}
