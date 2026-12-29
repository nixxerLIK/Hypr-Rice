// Итоги дня: экранное время и музыка. Каждый день с нуля
import Quickshell
import Quickshell.Io
import QtQuick

PanelWindow {
    id: win
    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    color: "#88000000"
    visible: Ui.summary

    IpcHandler { target: "summary"; function toggle(): void { Ui.summary = !Ui.summary } }

    readonly property var apps: Object.entries(Tracker.today).sort((a, b) => b[1] - a[1])
    readonly property var songs: Object.entries(Tracker.songs).filter(s => s[1].plays > 0).sort((a, b) => b[1].sec - a[1].sec)
    readonly property real music: songs.reduce((a, s) => a + s[1].sec, 0)

    MouseArea { anchors.fill: parent; onClicked: Ui.summary = false }

    Rectangle {
        anchors.centerIn: parent
        width: 440
        height: body.implicitHeight + 48
        radius: 30
        color: "transparent"
        Skin { menu: true }
        MouseArea { anchors.fill: parent }

        component Row3: Item {
            property string name
            property string value
            property real part
            width: 392
            height: 26
            Label { width: 290; elide: Text.ElideRight; textFormat: Text.PlainText; text: parent.name }
            Label { anchors.right: parent.right; text: parent.value }
            Rectangle { y: 20; height: 4; radius: 2; color: "#ffffff"; width: 392 * Math.min(1, parent.part) }
        }

        Column {
            id: body
            x: 24
            y: 24
            width: 392
            spacing: 8

            Label { text: "Итоги дня"; font.pixelSize: 26; font.bold: true }
            Label { text: new Date().toLocaleDateString(Qt.locale("ru_RU"), "dddd, d MMMM") }
            Label { topPadding: 10; text: "За экраном"; font.bold: true }
            Label { text: Tracker.nice(Tracker.total(Tracker.today)); font.pixelSize: 32; font.bold: true }
            Repeater {
                model: win.apps.slice(0, 4)
                Row3 {
                    required property var modelData
                    name: modelData[0].split(".").pop()
                    value: Tracker.nice(modelData[1])
                    part: modelData[1] / Math.max(1, Tracker.total(Tracker.today))
                }
            }
            Label { topPadding: 12; text: "Музыка: " + Tracker.nice(win.music) + ", треков: " + win.songs.length; font.bold: true }
            Label { visible: win.songs.length === 0; text: "Сегодня ещё ничего не слушал"; opacity: 0.7 }
            Repeater {
                model: win.songs.slice(0, 5)
                Row3 {
                    required property var modelData
                    required property int index
                    name: (index + 1) + ".  " + modelData[0]
                    value: modelData[1].plays + " раз"
                    part: modelData[1].sec / Math.max(1, win.songs[0][1].sec)
                }
            }
        }
    }
}
