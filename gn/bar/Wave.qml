// Плавная волна: растёт от самого низа, во всю ширину
import QtQuick

Canvas {
    id: wave
    property color tone: "#ffffff"
    Connections { target: Audio; enabled: wave.visible; function onValuesChanged() { wave.requestPaint() } }
    onPaint: {
        const c = getContext("2d")
        c.reset()
        const v = Audio.values, n = v.length
        if (n < 2) return
        const x = i => i / (n - 1) * width
        const y = i => height - (v[i] / 100) * height * 0.92   // запас сверху, пики не срезаются
        c.beginPath()
        c.moveTo(0, height)
        c.lineTo(0, y(0))
        for (let i = 1; i < n; i++)
            c.bezierCurveTo((x(i - 1) + x(i)) / 2, y(i - 1), (x(i - 1) + x(i)) / 2, y(i), x(i), y(i))
        c.lineTo(width, height)
        c.fillStyle = Qt.rgba(tone.r, tone.g, tone.b, 0.45)
        c.fill()
    }
}
