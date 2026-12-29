// Экранное время: раз в 5 секунд прибавляет время активному приложению
pragma Singleton
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland
import Quickshell.Services.Mpris
import QtQuick

Singleton {
    id: root
    property var days: ({})     // { "2026-01-01": { firefox: секунды } }
    readonly property var today: days[key(0)] ?? ({})

    function key(back) { return Qt.formatDate(new Date(Date.now() - back * 86400000), "yyyy-MM-dd") }
    function total(apps) { return Object.values(apps ?? {}).reduce((a, b) => a + b, 0) }
    function nice(s) { return (s >= 3600 ? Math.floor(s / 3600) + " ч " : "") + Math.floor(s % 3600 / 60) + " мин" }
    function start() {}

    // музыка за сегодня: { "название · автор": { sec, plays } }
    property var songs: ({})
    property string day: ""
    property string last: ""
    property int heard: 0
    function listen() {
        if (day !== key(0)) { day = key(0); songs = ({}); last = "" }   // новый день
        const p = Mpris.players.values.filter(x => x.isPlaying).sort((a, b) => (b.trackArtist ? 1 : 0) - (a.trackArtist ? 1 : 0))[0]
        if (!p || !p.trackTitle) return
        const name = p.trackTitle.replace(/\s*[|\-–—]\s*YouTube( Music)?\s*$/i, "") + (p.trackArtist ? " · " + p.trackArtist : "")
        heard = name === last ? heard + 5 : 5
        last = name
        const next = Object.assign({}, songs)
        const s = next[name] ?? { sec: 0, plays: 0 }
        // прослушиванием считается от 30 секунд
        next[name] = { sec: s.sec + 5, plays: s.plays + (heard === 30 ? 1 : 0) }
        songs = next
        songFile.setText(JSON.stringify({ day: day, songs: next }))
    }
    FileView {
        id: songFile
        path: Quickshell.statePath("songs.json")
        blockLoading: true
        printErrors: false
        onLoaded: { try { const d = JSON.parse(text()); root.day = d.day; root.songs = d.day === root.key(0) ? d.songs : {} } catch (e) {} }
    }

    // не считаем, если 2 минуты не трогали мышь и клавиатуру (видео не в счёт)
    IdleMonitor { id: idle; timeout: 120; respectInhibitors: true }
    FileView {
        id: file
        path: Quickshell.statePath("screentime.json")
        blockLoading: true
        printErrors: false
        onLoaded: { try { root.days = JSON.parse(text()) } catch (e) {} }
    }
    Timer {
        interval: 5000; running: true; repeat: true
        onTriggered: {
            root.listen()
            const app = Hyprland.activeToplevel?.wayland?.appId
            if (!app || idle.isIdle) return
            const next = {}
            for (let i = 0; i < 7; i++) if (root.days[root.key(i)]) next[root.key(i)] = root.days[root.key(i)]
            const day = next[root.key(0)] ?? {}
            day[app] = (day[app] ?? 0) + 5
            next[root.key(0)] = day
            root.days = next
            file.setText(JSON.stringify(next))
        }
    }
}
