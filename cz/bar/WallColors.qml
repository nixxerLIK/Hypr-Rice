// Берёт цвета из текущих обоев: красит бар и рамки окон
import Quickshell
import Quickshell.Io
import QtQuick

Scope {
    id: root
    property string wall: ""

    // раз в 2 секунды смотрим, какие обои на экране
    Process {
        id: query
        command: ["sh", "-c", "p=$({ awww query || swww query; } 2>/dev/null | sed -n 's/.*image: //p' | head -n1); [ -f \"$p\" ] || p=$(readlink -f \"$HOME/.cache/hyde/wall.set\"); echo \"$p\""]
        stdout: StdioCollector { onStreamFinished: root.wall = text.trim() }
    }
    Timer { interval: 2000; running: true; repeat: true; triggeredOnStart: true; onTriggered: query.running = true }

    ColorQuantizer {
        id: quant
        source: root.wall ? "file://" + encodeURI(root.wall).replace(/#/g, "%23") : ""
        depth: 3            // 8 основных цветов
        rescaleSize: 96
        onColorsChanged: apply.restart()
    }

    Connections {
        target: Config.s
        function onAutoColorChanged() { apply.restart() }
    }

    // ждём, пока HyDE закончит свою перекраску, чтобы наша была последней
    Timer {
        id: apply
        interval: 2500
        onTriggered: {
            if (!Config.s.autoColor || quant.colors.length === 0) return
            // самый сочный цвет, не слишком тёмный и не слишком светлый
            const score = c => c.hslSaturation * (1 - Math.abs(c.hslLightness - 0.55))
            const best = Array.from(quant.colors).reduce((a, b) => score(b) > score(a) ? b : a)
            const h = Math.max(0, best.hslHue)
            const s = best.hslSaturation < 0.12 ? 0 : best.hslSaturation   // ч/б обои дают серую тему

            const base = Qt.hsla(h, Math.min(s, 0.5), 0.11, 1)
            const accent = Qt.hsla(h, Math.min(s, 0.85), 0.72, 1)
            Config.s.base = base.toString()
            Config.s.border = accent.toString()

            const active = accent.toString().slice(1)
            const inactive = base.toString().slice(1)
            Quickshell.execDetached(["hyprctl", "eval",
                "hl.config({ general = { col = { active_border = 'rgba(" + active + "ff)', inactive_border = 'rgba(" + inactive + "aa)' } } })"])
        }
    }
}
