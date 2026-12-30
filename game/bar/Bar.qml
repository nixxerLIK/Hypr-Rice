// Сама панель: что и где стоит
import Quickshell
import Quickshell.Wayland
import Quickshell.Services.SystemTray
import QtQuick

PanelWindow {
    id: bar
    readonly property int pad: 6     // запас вокруг пилюль под свечение
    anchors { top: true; left: true; right: true }
    margins { top: Math.max(0, Config.s.barTop - pad); left: Math.max(0, Config.s.barSide - pad); right: Math.max(0, Config.s.barSide - pad) }
    implicitHeight: Config.s.barHeight + pad * 2
    exclusiveZone: Config.s.barHeight
    color: "transparent"
    WlrLayershell.namespace: "my-bar"

    mask: Region {
        Region { item: mediaBlock.visible ? mediaBlock : null }
        Region { item: leftBlock.visible ? leftBlock : null }
        Region { item: rightBlock }
        Region { item: trayBlock.visible ? trayBlock : null }
    }
    BackgroundEffect.blurRegion: Config.s.game ? null : glass
    property Region glass: Region {
        Region { item: mediaBlock.visible ? mediaBlock : null; radius: Config.s.barHeight / 2 }
        Region { item: leftBlock.visible ? leftBlock : null; radius: Config.s.barHeight / 2 }
        Region { item: rightBlock; radius: Config.s.barHeight / 2 }
        Region { item: trayBlock.visible ? trayBlock : null; radius: Config.s.barHeight / 2 }
    }

    // сообщаем островку, где в панели свободно
    Binding { target: Ui; property: "gapStart"; value: bar.margins.left + leftBlock.x + (leftBlock.visible ? leftBlock.width : 0) }
    Binding { target: Ui; property: "gapEnd"; value: bar.margins.left + (trayBlock.visible ? trayBlock.x : rightBlock.x) }

    Block {
        id: mediaBlock
        x: bar.pad
        y: bar.pad
        visible: (Config.s.cava || Config.s.player) && !Config.s.game
        Cava { visible: Config.s.cava && !Ui.compact; anchors.verticalCenter: parent.verticalCenter }
        Media { visible: Config.s.player }
    }
    Block {
        id: leftBlock
        x: mediaBlock.visible ? mediaBlock.x + mediaBlock.width + 8 : bar.pad
        y: bar.pad
        visible: Config.s.workspaces
        Workspaces {}
    }
    Block {
        id: trayBlock
        x: rightBlock.x - width - 8
        y: bar.pad
        clip: !Config.s.glow
        visible: Config.s.tray && SystemTray.items.values.length > 0
        Behavior on width { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }
        Tray {}
    }
    Block {
        id: rightBlock
        x: bar.width - width - bar.pad
        y: bar.pad
        KbLayout {}
        Network { visible: Config.s.network }
        Volume { visible: Config.s.volume }
        Battery {}
        Temp { visible: Config.s.temp && temp > 0 }
        Clock { visible: Config.s.clock }
        CalendarButton {}
        ControlButton {}
        Bell {}
        Power {}
    }
}
