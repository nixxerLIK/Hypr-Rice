// Текст: сначала с таймингами из LRCLIB, иначе обычный текст с Genius
import Quickshell
import Quickshell.Io
import QtQuick

Item {
    id: root
    property var player: null
    property real offset: 0
    property var lines: []
    property bool synced: false
    property string source: ""
    property string geniusUrl: ""
    property real position: 0
    property string key: player && player.trackTitle ? player.trackTitle + "|" + player.trackArtist : ""
    property string pendingKey: ""
    property string title: ""
    property string artist: ""

    readonly property bool found: lines.length > 0
    readonly property int index: {
        let i = -1
        while (i + 1 < lines.length && lines[i + 1].t <= position) i++
        return i
    }
    readonly property string current: !found ? "" : index >= 0 ? (lines[index].text || "♪") : "♪"
    readonly property string next: lines[index + 1]?.text ?? ""
    readonly property real progress: {
        if (!synced || source === "genius") return 1     // у Genius таймингов нет
        if (index < 0) return 0
        const t = lines[index].t
        const gap = (lines[index + 1]?.t ?? t + 5) - t
        return Math.max(0, Math.min(1, (position - t) / Math.min(gap, Math.max(1.5, current.length * 0.13))))
    }

    onKeyChanged: { page.running = false; lines = []; synced = false; source = ""; geniusUrl = ""; genius.running = false; wait.restart() }
    Timer { id: wait; interval: 700; onTriggered: root.start() }
    FrameAnimation {
        running: root.found && (root.player?.isPlaying ?? false)
        onTriggered: root.position = root.player.position + root.offset
    }

    function start() {
        if (!key) return
        let t = player.trackTitle
            .replace(/\s*[|\-–—]\s*YouTube( Music)?\s*$/i, "")
            .replace(/\s*[\(\[][^\)\]]*(official|video|audio|lyric|клип)[^\)\]]*[\)\]]/ig, "")
        let a = player.trackArtist.replace(/\s*- Topic$/, "")
        const parts = t.split(" - ")
        if (!a && parts.length > 1) { a = parts[0]; t = parts.slice(1).join(" - ") }
        if (a && t.toLowerCase().startsWith(a.toLowerCase() + " - ")) t = t.slice(a.length + 3)
        title = t
        artist = a
        lrclib(false)
    }
    function lrclib(loose) {
        const asked = key, length = player.length
        const xhr = new XMLHttpRequest()
        xhr.onreadystatechange = () => {
            if (xhr.readyState !== XMLHttpRequest.DONE || asked !== root.key) return
            const diff = r => Math.abs(r.duration - length)
            let best = null
            if (xhr.status === 200)
                best = JSON.parse(xhr.responseText)
                    .filter(r => r.syncedLyrics && (length <= 0 || diff(r) < 8))
                    .sort((x, y) => diff(x) - diff(y))[0]
            if (!best) { if (!loose) root.lrclib(true); else root.askGenius(); return }
            root.position = root.player.position
            root.synced = true
            root.source = "lrclib"
            root.lines = best.syncedLyrics.split("\n")
                .map(l => l.match(/^\[(\d+):(\d+(?:\.\d+)?)\](.*)$/))
                .filter(m => m)
                .map(m => ({ t: Number(m[1]) * 60 + Number(m[2]), text: m[3].trim() }))
        }
        xhr.open("GET", "https://lrclib.net/api/search?" + (loose
            ? "q=" + encodeURIComponent(title + " " + artist)
            : "track_name=" + encodeURIComponent(title) + "&artist_name=" + encodeURIComponent(artist)))
        xhr.send()
    }
    // запасной вариант: слова без таймингов со страницы Genius
    function askGenius() {
        pendingKey = key
        genius.command = ["python3", Quickshell.shellPath("genius.py"), artist, title]
        genius.running = true
    }
    Process {
        id: genius
        stderr: StdioCollector { onStreamFinished: if (text) console.log("genius:", text.trim().split("\n").pop()) }
        stdout: StdioCollector {
            onStreamFinished: {
                if (root.pendingKey !== root.key) return
                const found = text.split("\n").filter(l => l)
                if (!found.length) return
                // таймингов нет: раскладываем строки по длине трека, это примерно
                const length = root.player.length > 0 ? root.player.length : found.length * 4
                const step = length * 0.85 / found.length
                root.source = "genius"
                root.position = root.player.position
                root.lines = found.map((l, i) => ({ t: length * 0.07 + i * step, text: l }))
            }
        }
    }
}
