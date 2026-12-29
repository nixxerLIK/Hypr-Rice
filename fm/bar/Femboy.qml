// Фембой-режим: голубая тема и обои. Прошлые настройки запоминаются
pragma Singleton
import Quickshell
import Quickshell.Io
import QtQuick

Singleton {
    id: root
    readonly property bool on: state.on

    // прошлая версия меняла настройки темы: возвращаем их один раз
    Component.onCompleted: {
        const p = JSON.parse(state.prev || "{}")
        for (const k in p) Config.s[k] = p[k]
        state.prev = ""
    }

    function paint() { borders.restart() }

    function toggle() {
        state.on = !state.on
        if (state.on) borders.restart()
        Quickshell.execDetached(["sh", Quickshell.shellPath("femboy.sh"), state.on ? "on" : "off"])
    }

    // после перекраски HyDE ставим свои голубые рамки окон
    Timer {
        id: borders
        interval: 5000
        onTriggered: Quickshell.execDetached(["hyprctl", "eval",
            "hl.config({ general = { col = { active_border = { colors = { 'rgba(a9d4ffff)', 'rgba(e3f2ffff)' }, angle = 45 }, inactive_border = 'rgba(5f8fc4aa)' } } })"])
    }

    FileView {
        path: Quickshell.statePath("femboy.json")
        blockLoading: true
        printErrors: false
        onAdapterUpdated: writeAdapter()
        JsonAdapter {
            id: state
            property bool on: false
            property string prev: ""
        }
    }
}
