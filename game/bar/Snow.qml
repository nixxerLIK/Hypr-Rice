// Снегопад на рабочем столе: позади окон, мышь не ловит
import Quickshell
import Quickshell.Wayland
import QtQuick

PanelWindow {
    id: win
    visible: Config.s.snow && !Saver.active && !Config.s.game
    WlrLayershell.layer: WlrLayer.Bottom     // поменяй на Overlay, чтобы шёл поверх окон
    exclusionMode: ExclusionMode.Ignore
    anchors { top: true; bottom: true; left: true; right: true }
    color: "transparent"
    mask: Region {}

    Repeater {
        model: win.visible ? 140 : 0

        Rectangle {
            id: flake
            readonly property real size: 2 + Math.random() * 5
            readonly property real start: Math.random() * 1920
            readonly property int fall: 16000 - size * 1500 + Math.random() * 4000   // крупные падают быстрее
            property real sway: 0
            readonly property real offset: Math.random()     // с какой высоты начать
            property real t: 0

            width: size
            height: size
            radius: size / 2
            color: "#ffffff"
            opacity: 0.4 + size / 12
            x: (start % Math.max(1, win.width)) + sway
            y: ((offset + t) % 1) * (win.height + 20) - 10

            NumberAnimation on t {
                from: 0
                to: 1
                duration: flake.fall
                loops: Animation.Infinite
            }
            SequentialAnimation on sway {
                loops: Animation.Infinite
                NumberAnimation { to: 18; duration: 2000 + flake.size * 300; easing.type: Easing.InOutSine }
                NumberAnimation { to: -18; duration: 2000 + flake.size * 300; easing.type: Easing.InOutSine }
            }
        }
    }
}
