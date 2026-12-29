// Раскладка клавиатуры: слушает события Hyprland
import Quickshell.Hyprland
import Quickshell.Io
import QtQuick

Label {
    id: root
    property string layout: ""
    text: layout.startsWith("Russian") ? "RU" : layout.startsWith("English") ? "EN" : layout.slice(0, 2).toUpperCase()
    visible: layout !== ""
    font.bold: true

    // раскладка при запуске
    Process {
        running: true
        command: ["hyprctl", "-j", "devices"]
        stdout: StdioCollector {
            onStreamFinished: {
                const kb = JSON.parse(text).keyboards
                root.layout = (kb.find(k => k.main) ?? kb[0])?.active_keymap ?? ""
            }
        }
    }
    // дальше обновляем при каждом переключении
    Connections {
        target: Hyprland
        function onRawEvent(event) {
            if (event.name === "activelayout")
                root.layout = event.data.slice(event.data.indexOf(",") + 1)
        }
    }
}
