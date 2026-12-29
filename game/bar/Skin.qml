// Фон и обводка с градиентом для любой пилюли
import Quickshell
import QtQuick

Canvas {
    id: skin
    property bool menu: false
    property real radius: parent.radius
    property color a: menu ? Config.menuFill : Config.fill
    property color b: menu ? Config.menuFill2 : Config.fill2
    property color c: Config.s.border
    property color d: Config.s.border2
    property real line: menu && parent.inMenu === true ? 1 : Config.s.borderWidth
    anchors.fill: parent
    z: -1
    readonly property bool pastel: Femboy.on
    onPastelChanged: requestPaint()
    readonly property bool game: Config.s.game
    onGameChanged: requestPaint()
    onAChanged: requestPaint()
    onBChanged: requestPaint()
    onCChanged: requestPaint()
    onDChanged: requestPaint()
    onLineChanged: requestPaint()
    onRadiusChanged: requestPaint()
    onWidthChanged: requestPaint()
    onHeightChanged: requestPaint()

    // скрытое окно не перерисовывается: при открытии меню рисуем заново
    readonly property bool shown: QsWindow.window?.visible ?? false
    onShownChanged: if (shown) again.restart()
    Timer { id: again; interval: 30; onTriggered: skin.requestPaint() }

    onPaint: {
        const x = getContext("2d")
        x.reset()
        const css = k => "rgba(" + Math.round(k.r * 255) + "," + Math.round(k.g * 255) + "," + Math.round(k.b * 255) + "," + k.a + ")"
        const grad = (from, to) => {
            const g = x.createLinearGradient(0, 0, width, height)
            g.addColorStop(0, css(from))
            g.addColorStop(1, css(to))
            return g
        }
        const i = line / 2
        const r = Math.max(0, Math.min(radius, width / 2, height / 2) - i)
        x.beginPath()
        x.roundedRect(i, i, width - line, height - line, r, r)
        x.fillStyle = grad(Femboy.on ? Qt.color("#e66f9fd6") : a, Femboy.on ? Qt.color("#e69cc4ee") : b)
        x.fill()
        if (line > 0) {
            x.lineWidth = line
            x.strokeStyle = grad(Femboy.on ? Qt.color("#e3f2ff") : c, Femboy.on ? Qt.color("#ffc7dd") : d)
            x.stroke()
        }
    }
}
