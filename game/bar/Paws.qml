// Пушистый хвостик для пилюли
import QtQuick

Item {
    visible: Femboy.on && !Config.s.game

    Canvas {
        x: parent.width - 26
        y: parent.height - 8
        width: 44
        height: 30
        transformOrigin: Item.TopLeft
        SequentialAnimation on rotation {
            running: Femboy.on
            loops: Animation.Infinite
            NumberAnimation { from: -5; to: 7; duration: 1100; easing.type: Easing.InOutSine }
            NumberAnimation { from: 7; to: -5; duration: 1100; easing.type: Easing.InOutSine }
        }
        onPaint: {
            const c = getContext("2d")
            c.reset()
            // пушистый: круги от тонкого основания к толстой середине и белому кончику
            for (let i = 0; i <= 40; i++) {
                const t = i / 40, u = 1 - t
                const x = u * u * u * 6 + 3 * u * u * t * 8 + 3 * u * t * t * 34 + t * t * t * 36
                const y = u * u * u * 4 + 3 * u * u * t * 28 + 3 * u * t * t * 30 + t * t * t * 9
                c.beginPath()
                c.arc(x, y, 3 + 3.5 * Math.sin(Math.PI * Math.min(1, t * 0.9 + 0.05)), 0, 2 * Math.PI)
                c.fillStyle = t > 0.78 ? "#ffffff" : "#a9cdf5"
                c.fill()
            }
        }
    }
}
