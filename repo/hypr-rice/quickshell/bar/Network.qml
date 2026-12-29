// Wi-Fi: имя сети, клик открывает nmtui
import Quickshell
import Quickshell.Io
import QtQuick

Label {
    id: root
    property string ssid: ""
    text: Ui.compact ? "\uf1eb" : ssid ? "\uf1eb  " + ssid : "\uf1eb  нет Wi-Fi"
    textFormat: Text.PlainText
    opacity: ssid ? 1 : 0.5

    Process {
        id: proc
        command: ["sh", "-c", "LC_ALL=C nmcli -t -f ACTIVE,SSID dev wifi | grep '^yes' | cut -d: -f2-"]
        stdout: StdioCollector { onStreamFinished: root.ssid = text.trim() }
    }
    Timer { interval: 10000; running: true; repeat: true; triggeredOnStart: true; onTriggered: proc.running = true }

    MouseArea {
        anchors.fill: parent
        anchors.margins: -6
        onClicked: Quickshell.execDetached(["kitty", "-e", "nmtui"])
    }
}
