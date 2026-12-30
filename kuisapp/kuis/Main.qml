import QtQuick
import QtQuick.Window
import QtQuick.Effects
import QtCore

Window {
    id: win
    width: 920; height: 640; minimumWidth: 700
    visible: true
    title: "Kuis"
    color: "transparent"

    property bool dark: true
    property int page: 0
    property var now: null
    property string similarTitle: ""
    property string artistTitle: ""
    readonly property color ink: dark ? "#f5f5f7" : "#18181c"
    readonly property color soft: dark ? "#14ffffff" : "#0e000000"
    readonly property color accent: "#ff4d6d"
    Settings { property alias dark: win.dark }

    ListModel { id: recent }
    ListModel { id: similar }
    ListModel { id: artist }
    ListModel { id: results }
    ListModel { id: queue }

    function refresh() {
        recent.clear(); similar.clear(); artist.clear()
        for (const t of player.history().slice(0, 15)) recent.append(t)
        const titles = player.home()
        similarTitle = titles[0]; artistTitle = titles[1]
    }
    function play(i) {
        if (i < 0 || i >= queue.count) return
        const t = queue.get(i)
        now = { index: i, url: t.url, title: t.title, artist: t.artist, cover: t.cover }
        player.play(t.url, t.title, t.artist, t.cover, t.length)
    }
    function start(model, i) {
        queue.clear()
        for (let k = 0; k < model.count; k++) queue.append(model.get(k))
        play(i)
    }
    function time(s) { return Math.floor(s / 60) + ":" + String(Math.floor(s % 60)).padStart(2, "0") }
    Component.onCompleted: refresh()

    Connections {
        target: player
        function onFound(section, title, who, url, cover, length) {
            const model = section === "search" ? results : section === "similar" ? similar : artist
            model.append({ title: title, artist: who, url: url, cover: cover, length: length })
        }
        function onEnded() { win.play(win.now.index + 1) }
    }

    component T: Text { color: win.ink; font.pixelSize: 13; elide: Text.ElideRight; textFormat: Text.PlainText }
    component Btn: Rectangle {
        property alias text: l.text
        property bool active: false
        signal clicked()
        width: Math.max(38, l.implicitWidth + 28); height: 38; radius: 19
        color: active ? win.accent : h.hovered ? win.soft : "transparent"
        HoverHandler { id: h; cursorShape: Qt.PointingHandCursor }
        TapHandler { onTapped: parent.clicked() }
        T { id: l; anchors.centerIn: parent; font.pixelSize: 14; color: parent.active ? "white" : win.ink }
    }
    component Cover: Item {
        property alias source: img.source
        property real round: 14
        Rectangle { anchors.fill: parent; radius: parent.round; color: win.soft }
        Image { id: img; anchors.fill: parent; fillMode: Image.PreserveAspectCrop; visible: false; asynchronous: true }
        Rectangle { id: m; anchors.fill: parent; radius: parent.round; visible: false; layer.enabled: true }
        MultiEffect { anchors.fill: parent; source: img; maskEnabled: true; maskSource: m }
    }
    // полка с большими обложками
    component Shelf: Column {
        id: shelf
        property string title
        property var tracks
        width: parent.width; spacing: 10
        visible: tracks.count > 0
        T { text: shelf.title; width: parent.width; font.pixelSize: 20; font.bold: true }
        ListView {
            width: parent.width; height: 196
            orientation: ListView.Horizontal; spacing: 14; clip: true
            model: shelf.tracks
            delegate: Item {
                required property int index
                required property string title
                required property string artist
                required property string cover
                width: 144; height: 196
                HoverHandler { id: over; cursorShape: Qt.PointingHandCursor }
                TapHandler { onTapped: win.start(shelf.tracks, parent.index) }
                Cover {
                    width: 144; height: 144; source: parent.cover
                    scale: over.hovered ? 1.04 : 1
                    Behavior on scale { NumberAnimation { duration: 150 } }
                }
                T { y: 152; width: parent.width; text: parent.title; font.bold: true }
                T { y: 172; width: parent.width; text: parent.artist; opacity: 0.55; font.pixelSize: 12 }
            }
        }
    }

    Rectangle {
        anchors.fill: parent
        radius: 18
        color: win.dark ? "#cc0e0e12" : "#d9f6f6f9"

        Column {
            x: 14; y: 18; width: 140; spacing: 6
            T { text: "Kuis"; font.pixelSize: 28; font.bold: true; color: win.accent; leftPadding: 10; bottomPadding: 14 }
            Btn { width: 140; text: "Главная"; active: win.page === 0; onClicked: { win.page = 0; win.refresh() } }
            Btn { width: 140; text: "Поиск"; active: win.page === 1; onClicked: { win.page = 1; query.forceActiveFocus() } }
            Btn { width: 140; text: win.dark ? "Светлая тема" : "Тёмная тема"; onClicked: win.dark = !win.dark }
        }
        T { x: 24; y: parent.height - 124; width: 130; text: player.status; opacity: 0.6 }

        Item {
            x: 176; y: 18
            width: parent.width - 196; height: parent.height - 126
            clip: true

            Flickable {
                anchors.fill: parent
                visible: win.page === 0
                contentHeight: shelves.height
                Column {
                    id: shelves
                    width: parent.width; spacing: 22
                    T {
                        visible: recent.count === 0
                        width: parent.width; wrapMode: Text.Wrap; font.pixelSize: 16
                        text: "Найди и включи пару песен в «Поиске», и здесь появятся подборки под твой вкус."
                    }
                    Shelf { title: win.similarTitle; tracks: similar }
                    Shelf { title: win.artistTitle; tracks: artist }
                    Shelf { title: "Недавно слушал"; tracks: recent }
                }
            }

            Item {
                anchors.fill: parent
                visible: win.page === 1
                Rectangle {
                    width: parent.width; height: 44; radius: 22; color: win.soft
                    TextInput {
                        id: query
                        anchors.fill: parent; anchors.leftMargin: 18; anchors.rightMargin: 18
                        verticalAlignment: Text.AlignVCenter; color: win.ink; font.pixelSize: 15; clip: true
                        onAccepted: if (text.trim()) { results.clear(); player.search(text.trim(), "ytmusic") }
                        T { visible: !query.text; text: "Песня, автор или ссылка, затем Enter"; opacity: 0.45; anchors.verticalCenter: parent.verticalCenter }
                    }
                }
                ListView {
                    anchors.fill: parent; anchors.topMargin: 56
                    model: results; spacing: 4; clip: true
                    delegate: Rectangle {
                        required property int index
                        required property string title
                        required property string artist
                        required property string cover
                        required property real length
                        width: ListView.view.width; height: 60; radius: 14
                        color: o.hovered ? win.soft : "transparent"
                        HoverHandler { id: o; cursorShape: Qt.PointingHandCursor }
                        TapHandler { onTapped: win.start(results, parent.index) }
                        Cover { x: 6; y: 6; width: 48; height: 48; round: 10; source: parent.cover }
                        T { x: 66; y: 12; width: parent.width - 130; text: parent.title; font.bold: true }
                        T { x: 66; y: 32; width: parent.width - 130; text: parent.artist; opacity: 0.55; font.pixelSize: 12 }
                        T { x: parent.width - 52; y: 22; text: parent.length ? win.time(parent.length) : ""; opacity: 0.55 }
                    }
                }
            }
        }

        Rectangle {
            x: 12; y: parent.height - 96; width: parent.width - 24; height: 84; radius: 22
            color: win.dark ? "#1cffffff" : "#ccffffff"

            Cover { x: 12; y: 12; width: 60; height: 60; source: win.now?.cover ?? "" }
            T { x: 84; y: 20; width: parent.width * 0.25; text: win.now?.title ?? "Ничего не играет"; font.bold: true }
            T { x: 84; y: 44; width: parent.width * 0.25; text: win.now?.artist ?? ""; opacity: 0.55 }

            Row {
                anchors.horizontalCenter: parent.horizontalCenter; y: 8; spacing: 8
                Btn { text: "⏮"; onClicked: if (win.now) win.play(win.now.index - 1) }
                Btn { text: player.paused ? "▶" : "⏸"; active: true; onClicked: player.toggle() }
                Btn { text: "⏭"; onClicked: if (win.now) win.play(win.now.index + 1) }
            }
            Rectangle {
                id: bar
                x: parent.width * 0.34; y: 62; width: parent.width * 0.46; height: 5; radius: 3; color: win.soft
                Rectangle { width: player.duration ? bar.width * player.position / player.duration : 0; height: 5; radius: 3; color: win.accent }
                MouseArea { anchors.fill: parent; anchors.margins: -8; onClicked: e => player.seek(Math.max(0, Math.min(1, (e.x - 8) / bar.width))) }
            }
            T { x: bar.x + bar.width + 12; y: 56; text: win.time(player.position) + " / " + win.time(player.duration); opacity: 0.55; font.pixelSize: 11 }
        }
    }
}
