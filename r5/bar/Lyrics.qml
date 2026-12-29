// Ищет текст с таймингами на lrclib.net и следит, какая строка сейчас звучит
import QtQuick

Item {
    id: root
    property var player: null
    property real offset: 0          // сдвиг в секундах: текст опаздывает, ставь 0.5; спешит, ставь -0.5
    property var lines: []
    property real position: 0
    property string key: player && player.trackTitle ? player.trackTitle + "|" + player.trackArtist : ""

    readonly property bool found: lines.length > 0
    readonly property bool synced: found   // так же называет это экран блокировки
    readonly property int index: {
        let i = -1
        while (i + 1 < lines.length && lines[i + 1].t <= position) i++
        return i
    }
    readonly property string current: index >= 0 ? (lines[index].text || "♪") : "♪"
    readonly property string next: lines[index + 1]?.text ?? ""
    // доля строки, которую уже «спели» (оценка по длине строки)
    readonly property real progress: {
        if (index < 0) return 0
        const t = lines[index].t
        const gap = (lines[index + 1]?.t ?? t + 5) - t
        const sung = Math.min(gap, Math.max(1.5, current.length * 0.13))
        return Math.max(0, Math.min(1, (position - t) / sung))
    }

    onKeyChanged: { lines = []; wait.restart() }
    // название и автор приходят не одновременно, немного ждём
    Timer { id: wait; interval: 700; onTriggered: root.search(false) }

    FrameAnimation {
        running: root.found && (root.player?.isPlaying ?? false)
        onTriggered: root.position = root.player.position + root.offset
    }

    function search(loose) {
        if (!key) return
        const asked = key
        let title = player.trackTitle
            .replace(/\s*[|\-–—]\s*YouTube( Music)?\s*$/i, "")
            .replace(/\s*[\(\[][^\)\]]*(official|video|audio|lyric|клип)[^\)\]]*[\)\]]/ig, "")
        let artist = player.trackArtist.replace(/\s*- Topic$/, "")
        const parts = title.split(" - ")
        if (!artist && parts.length > 1) { artist = parts[0]; title = parts.slice(1).join(" - ") }
        // "Исполнитель - Название" в названии: убираем повтор исполнителя
        const prefix = artist.toLowerCase() + " - "
        if (artist && title.toLowerCase().startsWith(prefix)) title = title.slice(prefix.length)
        const length = player.length

        const url = "https://lrclib.net/api/search?" + (loose
            ? "q=" + encodeURIComponent(title + " " + artist)
            : "track_name=" + encodeURIComponent(title) + "&artist_name=" + encodeURIComponent(artist))
        const xhr = new XMLHttpRequest()
        xhr.onreadystatechange = () => {
            if (xhr.readyState !== XMLHttpRequest.DONE || asked !== root.key) return
            if (xhr.status !== 200) { console.log("lrclib ответил", xhr.status); return }
            const diff = r => Math.abs(r.duration - length)
            // только с таймингами и похожей длиной трека
            const best = JSON.parse(xhr.responseText)
                .filter(r => r.syncedLyrics && (length <= 0 || diff(r) < 8))
                .sort((a, b) => diff(a) - diff(b))[0]
            if (!best) {
                if (!loose) root.search(true)
                else console.log("текст не найден:", artist, "/", title)
                return
            }
            root.position = root.player.position
            root.lines = best.syncedLyrics.split("\n")
                .map(l => l.match(/^\[(\d+):(\d+(?:\.\d+)?)\](.*)$/))
                .filter(m => m)
                .map(m => ({ t: Number(m[1]) * 60 + Number(m[2]), text: m[3].trim() }))
        }
        xhr.open("GET", url)
        xhr.send()
    }
}
