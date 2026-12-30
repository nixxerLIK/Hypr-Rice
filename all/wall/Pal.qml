// Цвета из обоев, которые записал бар
import Quickshell
import Quickshell.Io
import QtQuick

Scope {
    property alias base: c.base
    property alias base2: c.base2
    property alias border: c.border
    property alias border2: c.border2
    // тот же цвет с прозрачностью
    function fade(color, a) { const k = Qt.color(color); return Qt.rgba(k.r, k.g, k.b, a) }

    FileView {
        path: Quickshell.env("HOME") + "/.cache/rice-colors.json"
        blockLoading: true
        printErrors: false
        watchChanges: true
        onFileChanged: reload()
        JsonAdapter {
            id: c
            property string base: "#000000"
            property string base2: "#000000"
            property string border: "#ffffff"
            property string border2: "#ffffff"
        }
    }
}
