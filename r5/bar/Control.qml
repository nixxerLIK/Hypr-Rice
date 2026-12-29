// Центр управления: что включено, видно по цвету и подписи
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Bluetooth
import QtQuick

PanelWindow {
    id: win
    anchors { top: true; bottom: true; left: true; right: true }
    exclusiveZone: 0
    color: "transparent"
    visible: Ui.control
    // чтобы можно было печатать пароль
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand
    property bool networks: false   // открыт ли список сетей
    property bool devices: false    // открыт ли список Bluetooth
    // ищем новые устройства, только пока список открыт
    Binding { target: win.bt; property: "discovering"; value: win.devices; when: win.bt?.enabled ?? false }
    Connections { target: Ui; function onControlChanged() { win.networks = false; win.devices = false } }

    readonly property var bt: Bluetooth.defaultAdapter
    readonly property var btDevice: Bluetooth.devices.values.find(d => d.connected) ?? null
    property real light: 0
    property bool wifi: false
    property string ssid: ""

    Process {
        id: state
        // каждая строка со своим именем, чтобы ничего не перепуталось
        command: ["sh", "-c", "export LC_ALL=C; echo light=$(brightnessctl -m | cut -d, -f4 | tr -d %); echo radio=$(nmcli radio wifi); nmcli -t -f TYPE,STATE,CONNECTION device | sed -n 's/^wifi:connected[^:]*:/ssid=/p' | head -n1"]
        stdout: StdioCollector {
            onStreamFinished: {
                const get = key => text.split("\n").find(l => l.startsWith(key + "="))?.slice(key.length + 1) ?? ""
                win.light = Number(get("light")) / 100
                win.wifi = get("radio") === "enabled"
                win.ssid = get("ssid")
            }
        }
    }
    Timer { interval: 3000; running: Ui.control; repeat: true; triggeredOnStart: true; onTriggered: state.running = true }

    component Tile: Rectangle {
        property string icon
        property string title
        property string status
        property bool active: false
        signal clicked()
        property bool arrow: false      // стрелка открывает список
        signal more()
        readonly property color ink: active ? "#16161c" : "#ffffff"
        width: 156
        height: 62
        radius: 20
        color: active ? Config.s.border : hover.hovered ? "#3affffff" : "#22ffffff"
        Behavior on color { ColorAnimation { duration: 150 } }
        HoverHandler { id: hover; cursorShape: Qt.PointingHandCursor }
        TapHandler { onTapped: point => point.position.x > parent.width - 36 && parent.arrow ? parent.more() : parent.clicked() }
        Label { visible: parent.arrow; anchors.right: parent.right; anchors.rightMargin: 14; anchors.verticalCenter: parent.verticalCenter; text: "\uf054"; color: parent.ink }
        Label { x: 16; anchors.verticalCenter: parent.verticalCenter; text: parent.icon; font.pixelSize: 20; color: parent.ink }
        Column {
            x: 48
            anchors.verticalCenter: parent.verticalCenter
            Label { text: parent.parent.title; font.bold: true; color: parent.parent.ink }
            Label { width: 80; elide: Text.ElideRight; textFormat: Text.PlainText; text: parent.parent.status; font.pixelSize: 10; color: parent.parent.ink; opacity: 0.75 }
        }
    }

    // толстый ползунок с подписью внутри
    component Slide: Rectangle {
        id: slide
        property string icon
        property string title
        property real value
        signal moved(real v)
        width: 320
        height: 46
        radius: 23
        color: "#22ffffff"
        Rectangle {
            width: Math.max(slide.height, slide.width * Math.min(1, slide.value))
            height: slide.height
            radius: 23
            color: Config.s.border
        }
        Label { x: 16; anchors.verticalCenter: parent.verticalCenter; text: slide.icon; font.pixelSize: 18; color: "#16161c" }
        // подпись темнеет, когда под ней заливка
        Label { x: 48; anchors.verticalCenter: parent.verticalCenter; text: slide.title; font.bold: true; color: slide.value > 0.45 ? "#16161c" : "#ffffff" }
        Label { anchors.right: parent.right; anchors.rightMargin: 16; anchors.verticalCenter: parent.verticalCenter; text: Math.round(slide.value * 100) + "%"; color: slide.value > 0.93 ? "#16161c" : "#ffffff" }
        MouseArea {
            anchors.fill: parent
            function set(x) { slide.moved(Math.max(0, Math.min(1, x / width))) }
            onPressed: mouse => set(mouse.x)
            onPositionChanged: mouse => set(mouse.x)
            onWheel: wheel => slide.moved(Math.max(0, Math.min(1, slide.value + wheel.angleDelta.y / 2400)))
        }
    }

    MouseArea { anchors.fill: parent; onClicked: Ui.control = false }

    Rectangle {
        anchors.right: parent.right
        anchors.rightMargin: 8
        y: Ui.control ? 8 : -20
        Behavior on y { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }
        width: 352
        height: (win.networks ? list.implicitHeight : win.devices ? bluez.implicitHeight : body.implicitHeight) + 32
        radius: 26
        color: "transparent"
        Skin { menu: true }
        MouseArea { anchors.fill: parent }

        BtList {
            id: bluez
            x: 16
            y: 16
            visible: win.devices
            onBack: win.devices = false
        }

        WifiList {
            id: list
            x: 16
            y: 16
            visible: win.networks
            onBack: win.networks = false
        }

        Column {
            id: body
            visible: !win.networks && !win.devices
            x: 16
            y: 16
            spacing: 10

            Label { text: "Быстрые настройки"; font.pixelSize: 15; font.bold: true }
            Grid {
                columns: 2
                spacing: 8
                Tile {
                    icon: "\uf1eb"
                    title: "Wi-Fi"
                    active: win.wifi
                    status: !win.wifi ? "выключен" : win.ssid || "нет сети"
                    onClicked: { win.wifi = !win.wifi; Quickshell.execDetached(["nmcli", "radio", "wifi", win.wifi ? "on" : "off"]) }
                }
                Tile {
                    icon: "\uf293"
                    title: "Bluetooth"
                    arrow: true
                    onMore: win.devices = true
                    active: win.bt?.enabled ?? false
                    status: !active ? "выключен" : win.btDevice?.name ?? "включён"
                    onClicked: if (win.bt) win.bt.enabled = !win.bt.enabled
                }
                Tile {
                    icon: "\uf1f6"
                    title: "Тишина"
                    active: Notifs.dnd
                    status: Notifs.dnd ? "без всплывашек" : "выключена"
                    onClicked: Notifs.dnd = !Notifs.dnd
                }
                Tile {
                    icon: "\uf0ac"
                    title: "Сети"
                    status: "выбрать Wi-Fi"
                    onClicked: { win.networks = true; list.refresh() }
                }
            }
            Slide {
                icon: "\uf185"
                title: "Яркость"
                value: win.light
                onMoved: v => {
                    win.light = Math.max(0.05, v)
                    Quickshell.execDetached(["brightnessctl", "set", Math.round(win.light * 100) + "%"])
                }
            }
        }
    }
}
