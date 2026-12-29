// Все настройки; сохраняются в settings.json
pragma Singleton
import Quickshell
import Quickshell.Io
import QtQuick

Singleton {
    property alias s: store
    readonly property color fill: { const c = Qt.color(store.base); return Qt.rgba(c.r, c.g, c.b, store.alpha) }
    // цвет меню и уведомлений: та же тема, но почти непрозрачная
    readonly property color menuFill: { const c = Qt.tint("#ffffff", fill); return Qt.rgba(c.r, c.g, c.b, 0.95) }

    readonly property color fill2: { const c = Qt.color(store.base2); return Qt.rgba(c.r, c.g, c.b, store.alpha) }
    readonly property color menuFill2: { const c = Qt.tint("#ffffff", fill2); return Qt.rgba(c.r, c.g, c.b, 0.95) }

    FileView {
        path: Quickshell.statePath("settings.json")
        blockLoading: true
        printErrors: false
        onAdapterUpdated: writeAdapter()

        JsonAdapter {
            id: store
            property string base: "#000000"
            property real alpha: 0.53
            property string border: "#ffffff"
            property real borderWidth: 1.5
            property bool glow: false
            property bool autoColor: true
            property bool snow: false
            property bool songTint: true
            property string base2: "#000000"
            property string border2: "#ffffff"

            property int barHeight: 36
            property int barTop: 6
            property int barSide: 8
            property bool cava: true
            property bool player: true
            property bool workspaces: true
            property bool tray: true
            property bool network: true
            property bool volume: true
            property bool temp: true
            property bool clock: true

            property int islandWidth: 330
            property int islandHeight: 36
            property int lyricWidth: 300
            property bool islandTime: true
            property bool islandWeather: true
            property bool islandLyrics: true
        }
    }
}
