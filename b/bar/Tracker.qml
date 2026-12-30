// Экранное время: раз в 5 секунд прибавляет время активному приложению
pragma Singleton
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland
import QtQuick

Singleton {
    id: root
    property var days: ({})     // { "2026-01-01": { firefox: секунды } }
    readonly property var today: days[key(0)] ?? ({})

    function key(back) { return Qt.formatDate(new Date(Date.now() - back * 86400000), "yyyy-MM-dd") }
    function total(apps) { return Object.values(apps ?? {}).reduce((a, b) => a + b, 0) }
    function nice(s) { return (s >= 3600 ? Math.floor(s / 3600) + " ч " : "") + Math.floor(s % 3600 / 60) + " мин" }
    function start() {}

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
