// Текст: сначала с таймингами из LRCLIB, иначе ссылка на страницу Genius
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
    readonly property string current: !synced ? (lines[0]?.text ?? "") : index >= 0 ? (lines[index].text || "♪") : "♪"
    readonly property string next: synced ? (lines[index + 1]?.text ?? "") : ""
    readonly property real progress: {
        if (!synced) return 1
        if (index < 0) return 0
        const t = lines[index].t
        const gap = (lines[index + 1]?.t ?? t + 5) - t
        return Math.max(0, Math.min(1, (position - t) / Math.min(gap, Math.max(1.5, current.length * 0.13))))
    }

    onKeyChanged: { lines = []; synced = false; source = ""; geniusUrl = ""; genius.running = false; wait.restart() }
    Timer { id: wait; interval: 700; onTriggered: root.start() }
    FrameAnimation {
        running: root.synced && (root.player?.isPlaying ?? false)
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
    // через curl: запросы из Qt Genius отклоняет с 403
    function askGenius() {
        pendingKey = key
        genius.command = ["sh", "-c",
            "t=$(cat \"$HOME/.config/genius_token\" 2>/dev/null); [ -n \"$t\" ] && curl -sf --max-time 10 -H \"Authorization: Bearer $t\" \"$1\"",
            "sh", "https://api.genius.com/search?q=" + encodeURIComponent(artist + " " + title)]
        genius.running = true
    }
    Process {
        id: genius
        stdout: StdioCollector {
            onStreamFinished: {
                if (root.pendingKey !== root.key || !text) return
                const norm = s => s.toLowerCase().replace(/[^a-zа-яё0-9]/g, "")
                const want = norm(root.title), who = norm(root.artist)
                const best = JSON.parse(text).response.hits.map(h => h.result).find(r => {
                    const t = norm(r.title), a = norm(r.primary_artist.name)
                    return (want && t && (t.includes(want) || want.includes(t))) && (!who || a.includes(who) || who.includes(a) || t === want)
                })
                if (!best) return
                root.source = "genius"
                root.geniusUrl = best.url
                root.lines = [{ t: 0, text: "Текст есть на Genius" }]
            }
        }
    }
}
