import Quickshell
import Quickshell.Io
import Quickshell.Bluetooth
import Quickshell.Widgets
import Quickshell.Wayland
import Quickshell.Services.Mpris
import Quickshell.Services.Pipewire
import Quickshell.Services.UPower
import QtQuick

PanelWindow {
    id: win
    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.namespace: "dynamic-island"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand
    exclusionMode: ExclusionMode.Ignore
    anchors { top: true; bottom: true; left: true; right: true }
    color: "transparent"
    mask: Region { item: pill; Region { item: win.settings ? outside : null } }
    BackgroundEffect.blurRegion: Region {
        item: pill
        radius: pill.radius
        Region { item: win.settings ? prefs : null; radius: 18 }
    }

    property int cell: 40
    // позиция и размер хранятся в файле и переживают перезапуск
    property alias col: saved.col     // клетки от центра экрана
    property alias row: saved.row     // клетки от верха
    property alias zoom: saved.zoom   // масштаб (Ctrl + колёсико)

    FileView {
        path: Quickshell.statePath("island.json")
        blockLoading: true        // читаем до первой отрисовки
        printErrors: false        // при первом запуске файла ещё нет
        onAdapterUpdated: writeAdapter()

        JsonAdapter {
            id: saved
            property int col: 0
            property int row: 0
            property real zoom: 1.0
        }
    }
    property bool expanded: false
    readonly property bool playing: player?.isPlaying ?? false

    // цвет островка берётся из обложки песни, тему панели не трогает
    ColorQuantizer { id: art; source: win.player?.trackArtUrl ?? ""; depth: 3; rescaleSize: 48 }
    readonly property var songColor: {
        const list = Array.from(art.colors)
        const score = c => c.hslSaturation * (1 - Math.abs(c.hslLightness - 0.5))
        return list.length ? list.reduce((a, b) => score(b) > score(a) ? b : a) : null
    }
    function tone(light, alpha, fallback) {
        const c = Config.s.songTint ? songColor : null
        return c ? Qt.hsla(Math.max(0, c.hslHue), Math.min(0.75, c.hslSaturation), light, alpha) : fallback
    }

    // подключили наушники: на 4 секунды показываем их заряд
    readonly property var headset: Bluetooth.devices.values.find(d => d.connected && d.icon.startsWith("audio")) ?? null
    property bool showHeadset: false
    onHeadsetChanged: { showHeadset = headset !== null; if (showHeadset) headsetTimer.restart() }
    Timer { id: headsetTimer; interval: 4000; onTriggered: win.showHeadset = false }

    // полоска громкости и яркости
    property string osdIcon: ""     // пусто = полоска скрыта
    property real osdValue: 0
    property int light: -1
    property bool ready: false
    readonly property bool busy: showHeadset || osdIcon !== ""
    function showOsd(icon, value) {
        if (!ready) return
        osdIcon = icon
        osdValue = value
        osdTimer.restart()
    }
    Timer { id: osdTimer; interval: 1600; onTriggered: win.osdIcon = "" }
    Timer { interval: 2500; running: true; onTriggered: win.ready = true }
    Connections {
        target: win.sink?.audio ?? null
        function onVolumeChanged() { win.showOsd("\uf028", win.sink.audio.volume) }
        function onMutedChanged() { win.showOsd(win.sink.audio.muted ? "\uf026" : "\uf028", win.sink.audio.muted ? 0 : win.sink.audio.volume) }
    }
    Process {
        id: lightProc
        command: ["sh", "-c", "brightnessctl -m | cut -d, -f4 | tr -d %"]
        stdout: StdioCollector {
            onStreamFinished: {
                const v = Number(text.trim())
                if (win.light >= 0 && v !== win.light) win.showOsd("\uf185", v / 100)
                win.light = v
            }
        }
    }
    Timer { interval: 500; running: true; repeat: true; onTriggered: lightProc.running = true }

    property bool dash: false       // вторая страница (колёсико вниз)
    onExpandedChanged: if (!expanded) dash = false
    property int recording: -1      // секунды записи, -1 = не пишем
    readonly property string recTime: Math.floor(recording / 60) + ":" + String(recording % 60).padStart(2, "0")

    Process {
        id: recProc
        command: ["sh", "-c", "ps -o etimes= -C wf-recorder | head -n1"]
        stdout: StdioCollector { onStreamFinished: win.recording = text.trim() ? Number(text.trim()) : -1 }
    }
    Timer { interval: 1000; running: true; repeat: true; onTriggered: recProc.running = true }
    property bool settings: false
    onSettingsChanged: if (!settings) closeTimer.restart()
    property bool dragging: false

    property string city: ""        // например "Moscow"; пусто = определить по IP
    property string weather: ""
    readonly property real collapsedWidth: Math.max(120, mini.implicitWidth + 28)

    // Погода: та же команда curl, которую можно проверить в терминале
    Process {
        id: weatherProc
        command: ["curl", "-sf", "--max-time", "15",
                  "https://wttr.in/" + encodeURIComponent(win.city) + "?m&format=%25c%25t"]
        stdout: StdioCollector {
            onStreamFinished: {
                const t = text.trim()
                if (t.includes("°") && t.length < 30) win.weather = t.replace(/\s+/g, " ").replace("+", "")
                else console.log("погода не получена:", t.slice(0, 80))
            }
        }
    }
    Timer {
        interval: win.weather ? 900000 : 60000   // 15 минут, пока пусто: раз в минуту
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: weatherProc.running = true
    }

    // Из всех источников берём играющий, а при равенстве тот, где есть обложка и автор
    readonly property var player: {
        const score = p => (p.isPlaying ? 4 : 0) + (p.trackArtUrl ? 2 : 0) + (p.trackArtist ? 1 : 0)
        return Mpris.players.values.reduce((best, p) => !best || score(p) > score(best) ? p : best, null)
    }
    readonly property var sink: Pipewire.defaultAudioSink
    readonly property var battery: UPower.displayDevice

    PwObjectTracker { objects: [win.sink] }
    Lyrics { id: lyrics; player: win.player }

    SystemClock { id: clock; precision: SystemClock.Minutes }

    // небольшая задержка, чтобы меню не дёргалось
    Timer {
        id: closeTimer
        interval: 300
        onTriggered: if (!win.settings) win.expanded = false
    }

    component Label: Text {
        color: "#ffffff"
        font.family: "JetBrainsMono Nerd Font"
        font.pixelSize: 14
    }
    component Button: Label {
        signal clicked()
        font.pixelSize: 20
        MouseArea {
            anchors.fill: parent
            anchors.margins: -8
            cursorShape: Qt.PointingHandCursor
            onClicked: parent.clicked()
        }
    }

    // Бегущая строка: едет, только если текст не помещается
    component Marquee: Item {
        id: marquee
        property alias text: line.text
        property alias font: line.font
        property bool active: false
        implicitHeight: line.implicitHeight
        clip: true

        function restart() {
            scroll.stop()
            line.x = 0
            if (active && line.implicitWidth > width) scroll.start()
        }
        onTextChanged: Qt.callLater(restart)
        onWidthChanged: Qt.callLater(restart)
        onActiveChanged: Qt.callLater(restart)

        Label { id: line; textFormat: Text.PlainText }

        SequentialAnimation {
            id: scroll
            loops: Animation.Infinite
            PauseAnimation { duration: 1500 }
            NumberAnimation {
                target: line
                property: "x"
                to: marquee.width - line.implicitWidth
                duration: Math.max(0, line.implicitWidth - marquee.width) * 30
            }
            PauseAnimation { duration: 1500 }
            PropertyAction { target: line; property: "x"; value: 0 }
        }
    }

    component Chip: Rectangle {
        property alias text: chipText.text
        width: chipText.implicitWidth + 16
        height: 24
        radius: 12
        color: "#22ffffff"
        Label { id: chipText; anchors.centerIn: parent; font.pixelSize: 11 }
    }

    // клик мимо настроек закрывает и их, и меню островка
    MouseArea {
        id: outside
        anchors.fill: parent
        enabled: win.settings
        onClicked: {
            win.settings = false
            closeTimer.stop()
            win.expanded = false
        }
    }

    Glow { anchors.fill: pill; radius: pill.radius; z: 0 }

    Paws { anchors.fill: pill }

    Rectangle {
        id: pill
        property real centerX: win.width / 2 + win.col * win.cell
        // в ряду панели островок отъезжает в свободное место и при нехватке уменьшается
        readonly property bool inBar: win.row === 0 && !win.dragging && Ui.gap > 16
        readonly property real room: Ui.gap - 16
        readonly property real narrow: inBar ? Math.min(win.collapsedWidth * win.zoom, Math.max(60, room)) : win.collapsedWidth * win.zoom
        property real shift: {
            if (!inBar) return 0
            const half = narrow / 2
            const wanted = win.width / 2 + win.col * win.cell
            return Math.max(Ui.gapStart + 8 + half, Math.min(Ui.gapEnd - 8 - half, wanted)) - wanted
        }
        x: Math.max(0, Math.min(win.width - width, centerX + shift - width / 2))
        y: Math.max(0, Math.min(win.height - height, 6 + win.row * win.cell))
        width: win.dash ? 392 : win.expanded ? Config.s.islandWidth * win.zoom : narrow
        height: win.dash ? 276 : (win.expanded ? (lyrics.found ? 162 : 140) + (win.recording >= 0 ? 32 : 0) : Config.s.islandHeight) * win.zoom
        radius: Math.min(height / 2, 28 * win.zoom)
        color: "transparent"
        Skin {
            radius: pill.radius
            a: win.tone(0.22, Math.min(1, Config.s.alpha + 0.2), Config.fill)
            b: win.tone(0.1, Math.min(1, Config.s.alpha + 0.2), Config.fill2)
            c: win.tone(0.72, 1, Config.s.border)
            d: win.tone(0.5, 1, Config.s.border2)
        }
        clip: true

        Behavior on centerX { NumberAnimation { duration: 120 } }
        Behavior on shift   { NumberAnimation { duration: 200 } }
        Behavior on y       { NumberAnimation { duration: 120 } }
        Behavior on width   { NumberAnimation { duration: 300; easing.type: Easing.OutCubic } }
        Behavior on height  { NumberAnimation { duration: 300; easing.type: Easing.OutCubic } }

        HoverHandler {
            onHoveredChanged: {
                if (hovered && !win.dragging) { closeTimer.stop(); win.expanded = true }
                else closeTimer.restart()
            }
        }

        // Перетаскивание и колёсико. Лежит под кнопками
        MouseArea {
            anchors.fill: parent
            property real grabX: 0
            property real grabY: 0

            onPressed: mouse => {
                const p = mapToItem(win.contentItem, mouse.x, mouse.y)
                grabX = p.x - pill.centerX
                grabY = p.y - pill.y
            }
            onPositionChanged: mouse => {
                if (!win.dragging) {
                    if (!(mouse.modifiers & Qt.ControlModifier)) return
                    win.dragging = true
                    win.expanded = false   // таскаем свёрнутую пилюлю
                    grabX = 0
                    grabY = 18 * win.zoom
                }
                const p = mapToItem(win.contentItem, mouse.x, mouse.y)
                const maxCol = Math.floor((win.width - win.collapsedWidth * win.zoom) / 2 / win.cell)
                const maxRow = Math.floor((win.height - 36 * win.zoom - 6) / win.cell)
                const c = Math.round((p.x - grabX - win.width / 2) / win.cell)
                const r = Math.round((p.y - grabY - 6) / win.cell)
                win.col = Math.max(-maxCol, Math.min(maxCol, c))
                win.row = Math.max(0, Math.min(maxRow, r))
            }
            onReleased: win.dragging = false
            onCanceled: win.dragging = false

            onWheel: wheel => {
                if (!(wheel.modifiers & Qt.ControlModifier)) {
                    win.dash = wheel.angleDelta.y < 0
                    if (win.dash) win.expanded = true
                }
                if (wheel.modifiers & Qt.ControlModifier)
                    win.zoom = Math.max(0.7, Math.min(2.0, win.zoom + wheel.angleDelta.y / 1200))
            }
        }

        // Свёрнутый вид: время и погода
        Row {
            id: mini
            readonly property bool singing: !win.busy && Config.s.islandLyrics && lyrics.found && win.playing
            anchors.centerIn: parent
            spacing: 10
            scale: win.zoom
            opacity: win.expanded ? 0 : 1
            Behavior on opacity { NumberAnimation { duration: 150 } }

            Label {
                anchors.verticalCenter: parent.verticalCenter
                visible: win.showHeadset && win.osdIcon === ""
                text: "\uf025  " + (win.headset?.name ?? "") + (win.headset?.batteryAvailable ? "  " + Math.round(win.headset.battery * 100) + "%" : "")
                font.pixelSize: 12
            }
            Label {
                anchors.verticalCenter: parent.verticalCenter
                visible: win.osdIcon !== ""
                text: win.osdIcon
            }
            Rectangle {
                anchors.verticalCenter: parent.verticalCenter
                visible: win.osdIcon !== ""
                width: 120; height: 6; radius: 3
                color: "#44ffffff"
                Rectangle { width: parent.width * Math.min(1, win.osdValue); height: 6; radius: 3; color: win.osdValue > 1 ? "#ffb45c" : "#ffffff" }
            }
            Label {
                anchors.verticalCenter: parent.verticalCenter
                visible: win.osdIcon !== ""
                text: Math.round(win.osdValue * 100) + "%"
            }
            // идёт запись: только красная точка
            Rectangle {
                anchors.verticalCenter: parent.verticalCenter
                visible: win.recording >= 0
                width: 9
                height: 9
                radius: 5
                color: "#ff4d4d"
            }

            ClippingRectangle {
                visible: mini.singing
                anchors.verticalCenter: parent.verticalCenter
                width: 26
                height: 26
                radius: 13
                color: "#33ffffff"
                Label { anchors.centerIn: parent; text: "\uf001"; font.pixelSize: 12 }
                Image {
                    anchors.fill: parent
                    source: win.player?.trackArtUrl ?? ""
                    fillMode: Image.PreserveAspectCrop
                    asynchronous: true
                }
            }
            Item {
                visible: mini.singing
                anchors.verticalCenter: parent.verticalCenter
                    // по длине строки, максимум пока не упрётся в виджеты панели
                width: words.width
                height: 20
                Karaoke {
                    id: words
                    anchors.centerIn: parent
                    line: lyrics.current
                    progress: lyrics.progress
                    maxWidth: pill.inBar ? Math.max(40, pill.room / win.zoom - 66 - (win.recording >= 0 ? 19 : 0)) : Config.s.lyricWidth
                    size: 12
                }
            }
            Label {
                anchors.verticalCenter: parent.verticalCenter
                visible: !win.busy && !mini.singing && Config.s.islandTime
                text: Qt.formatDateTime(clock.date, "HH:mm")
                font.pixelSize: 15
                font.bold: true
            }
            Label {
                anchors.verticalCenter: parent.verticalCenter
                visible: !win.busy && !mini.singing && Config.s.islandWeather && win.weather !== "" && !(pill.inBar && pill.room < 150)
                text: win.weather
                font.pixelSize: 13
            }
        }

        Dash {
            anchors.centerIn: parent
            visible: win.dash
        }

        // Раскрытое меню
        Column {
            anchors.centerIn: parent
            width: Config.s.islandWidth - 24
            spacing: 8
            scale: win.zoom
            visible: opacity > 0
            opacity: win.expanded && !win.dash ? 1 : 0
            Behavior on opacity { NumberAnimation { duration: 200 } }

            Chip {
                anchors.horizontalCenter: parent.horizontalCenter
                visible: win.recording >= 0
                text: "● " + win.recTime + "  остановить запись"
                MouseArea { anchors.fill: parent; onClicked: Quickshell.execDetached(["pkill", "-INT", "-x", "wf-recorder"]) }
            }

            // Верх: время и дата слева, статусы справа
            Item {
                width: parent.width
                height: 26

                Row {
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 8
                    Label { id: bigTime; text: Qt.formatDateTime(clock.date, "HH:mm"); font.pixelSize: 18; font.bold: true }
                    Label {
                        anchors.baseline: bigTime.baseline
                        text: clock.date.toLocaleDateString(Qt.locale("ru_RU"), "ddd, d MMM")
                        font.pixelSize: 11
                        opacity: 0.7
                    }
                }

                Row {
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 6

                    // колёсико: громкость, клик: без звука
                    Chip {
                        text: (win.sink?.audio?.muted ? "\uf026  " : "\uf028  ")
                              + Math.round((win.sink?.audio?.volume ?? 0) * 100) + "%"
                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: if (win.sink?.audio) win.sink.audio.muted = !win.sink.audio.muted
                            onWheel: wheel => {
                                if ((wheel.modifiers & Qt.ControlModifier) || !win.sink?.audio) {
                                    wheel.accepted = false
                                    return
                                }
                                const v = win.sink.audio.volume + wheel.angleDelta.y / 2400
                                win.sink.audio.volume = Math.max(0, Math.min(1.5, v))
                            }
                        }
                    }
                    Chip {
                        text: "\uf0c9"
                        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: win.settings = !win.settings }
                    }
                    Chip {
                        visible: win.battery?.isLaptopBattery ?? false
                        text: batt.text
                        Battery { id: batt; visible: false }
                    }
                }
            }

            // Низ: компактный плеер (обложка, текст, кнопки)
            Rectangle {
                width: parent.width
                height: 50
                radius: 14
                color: "#22ffffff"

                ClippingRectangle {
                    id: cover
                    x: 6
                    width: 38
                    height: 38
                    radius: 9
                    color: "#33ffffff"
                    anchors.verticalCenter: parent.verticalCenter

                    Label { anchors.centerIn: parent; text: "\uf001"; font.pixelSize: 18 }  // нота, если обложки нет
                    Image {
                        anchors.fill: parent
                        source: win.player?.trackArtUrl ?? ""
                        fillMode: Image.PreserveAspectCrop
                        asynchronous: true
                    }
                }

                Column {
                    anchors.left: cover.right
                    anchors.leftMargin: 8
                    anchors.right: controls.left
                    anchors.rightMargin: 10
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 2

                    Marquee {
                        width: parent.width
                        active: win.expanded
                        font.pixelSize: 12
                        font.bold: true
                        // убираем хвост вроде "| YouTube Music"
                        text: win.player
                              ? win.player.trackTitle.replace(/\s*[|\-–—]\s*YouTube( Music)?\s*$/i, "")
                              : "Ничего не играет"
                    }
                    Marquee {
                        width: parent.width
                        active: win.expanded
                        font.pixelSize: 11
                        opacity: 0.7
                        visible: text !== ""
                        text: win.player?.trackArtist ?? ""
                    }
                }

                Row {
                    id: controls
                    anchors.right: parent.right
                    anchors.rightMargin: 12
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 14
                    Button { text: "\uf048"; font.pixelSize: 14; onClicked: win.player?.previous() }
                    Button { text: win.player?.isPlaying ? "\uf04c" : "\uf04b"; font.pixelSize: 14; onClicked: win.player?.togglePlaying() }
                    Button { text: "\uf051"; font.pixelSize: 14; onClicked: win.player?.next() }
                }
            }

            // переключатели: фембой-режим и снег
            Row {
                spacing: 8      // без центрирования: прижаты к левому краю
                Chip {
                    text: "\uf1b0"
                    color: Femboy.on ? "#88a9d4ff" : "#22ffffff"
                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: Femboy.toggle() }
                }
                Chip {
                    text: "\uf080"
                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: Ui.summary = true }
                }
                Chip {
                    text: "\uf2dc"
                    color: Config.s.snow ? "#88ffffff" : "#22ffffff"
                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: Config.s.snow = !Config.s.snow }
                }
            }

            Karaoke {
                anchors.horizontalCenter: parent.horizontalCenter
                visible: lyrics.found
                line: lyrics.current
                progress: lyrics.progress
                maxWidth: parent.width
                size: 12
            }
        }
    }


    // настройки: справа от меню, а если не влезают, то слева
    SettingsPanel {
        id: prefs
        visible: win.settings
        readonly property real menu: Config.s.islandWidth * win.zoom
        readonly property real menuX: Math.max(0, Math.min(win.width - menu, pill.centerX + pill.shift - menu / 2))
        x: menuX + menu + 8 + width <= win.width ? menuX + menu + 8 : Math.max(0, menuX - width - 8)
        y: Math.max(0, Math.min(win.height - height, pill.y))
    }
}
