// Обложка играющей песни и кнопки переключения
import Quickshell.Widgets
import Quickshell.Services.Mpris
import QtQuick

Row {
    id: root
    spacing: 12

    // играющий источник, при равенстве тот, где есть обложка и автор
    readonly property var player: {
        const score = p => (p.isPlaying ? 4 : 0) + (p.trackArtUrl ? 2 : 0) + (p.trackArtist ? 1 : 0)
        return Mpris.players.values.reduce((best, p) => !best || score(p) > score(best) ? p : best, null)
    }

    component Button: Label {
        signal clicked()
        anchors.verticalCenter: parent.verticalCenter
        MouseArea {
            anchors.fill: parent
            anchors.margins: -6
            onClicked: parent.clicked()
        }
    }

    ClippingRectangle {
        width: 26
        height: 26
        radius: 13
        color: "#33ffffff"

        Label { anchors.centerIn: parent; text: "\uf001" }
        Image {
            anchors.fill: parent
            source: root.player?.trackArtUrl ?? ""
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
        }
    }

    Button { text: "\uf048"; onClicked: root.player?.previous() }
    Button { text: root.player?.isPlaying ? "\uf04c" : "\uf04b"; onClicked: root.player?.togglePlaying() }
    Button { text: "\uf051"; onClicked: root.player?.next() }
}
