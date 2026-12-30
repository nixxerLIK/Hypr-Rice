// Берёт цвета из текущих обоев: красит бар и рамки окон
import Quickshell
import Quickshell.Io
import QtQuick

Scope {
    id: root
    property string wall: ""

    FileView { id: shared; path: Quickshell.env("HOME") + "/.cache/rice-colors.json"; preload: false }
    FileView { id: rofi; path: Quickshell.env("HOME") + "/.config/rofi/colors.rasi"; preload: false }

    // раз в 2 секунды смотрим, какие обои на экране
    Process {
        id: query
        command: ["sh", "-c", "p=$({ awww query || swww query; } 2>/dev/null | sed -n 's/.*image: //p' | head -n1); [ -f \"$p\" ] || p=$(readlink -f \"$HOME/.cache/hyde/wall.set\"); echo \"$p\""]
        stdout: StdioCollector { onStreamFinished: root.wall = text.trim() }
    }
    Timer { interval: 2000; running: !Config.s.game; repeat: true; triggeredOnStart: true; onTriggered: query.running = true }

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
            if (Femboy.on) { Femboy.paint(); return }     // в режиме рамки всегда голубые
            if (!Config.s.autoColor || quant.colors.length === 0) return
            // самый сочный цвет, не слишком тёмный и не слишком светлый
            const score = c => c.hslSaturation * (1 - Math.abs(c.hslLightness - 0.55))
            const best = Array.from(quant.colors).reduce((a, b) => score(b) > score(a) ? b : a)
            const h = Math.max(0, best.hslHue)
            const s = best.hslSaturation < 0.12 ? 0 : best.hslSaturation   // ч/б обои дают серую тему

            // второй цвет: самый далёкий по оттенку из заметных, иначе соседний
            const far = c => Math.min(Math.abs(c.hslHue - h), 1 - Math.abs(c.hslHue - h))
            const others = Array.from(quant.colors).filter(c => c.hslSaturation > 0.25 && c.hslHue >= 0 && far(c) > 0.08)
            const h2 = others.length ? others.reduce((a, b) => score(b) > score(a) ? b : a).hslHue : (h + 0.13) % 1

            const base = Qt.hsla(h, Math.min(s, 0.55), 0.11, 1)
            const base2 = Qt.hsla(h2, Math.min(s, 0.55), s ? 0.16 : 0.22, 1)
            const accent = Qt.hsla(h, Math.min(s, 0.85), s ? 0.72 : 0.93, 1)
            const accent2 = Qt.hsla(h2, Math.min(s, 0.85), s ? 0.65 : 0.5, 1)
            Config.s.base = base.toString()
            Config.s.border = accent.toString()
            Config.s.base2 = base2.toString()
            Config.s.border2 = accent2.toString()

            const colors = { base: base.toString(), base2: base2.toString(), border: accent.toString(), border2: accent2.toString() }
            shared.setText(JSON.stringify(colors))
            // то же самое для rofi (последние две цифры: прозрачность)
            rofi.setText("* { active: " + colors.border + "55; line: " + colors.border + "; }\n"
                + "window { background-image: linear-gradient(135, " + colors.base + "cc, " + colors.base2 + "cc); }\n")

            const active = accent.toString().slice(1)
            const active2 = accent2.toString().slice(1)
            const inactive = base.toString().slice(1)
            Quickshell.execDetached(["hyprctl", "eval",
                "hl.config({ general = { col = { active_border = { colors = { 'rgba(" + active + "ff)', 'rgba(" + active2 + "ff)' }, angle = 45 }, inactive_border = 'rgba(" + inactive + "aa)' } } })"])
        }
    }
}
