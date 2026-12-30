// Внешний вид экрана блокировки
import Quickshell
import Quickshell.Io
import Quickshell.Widgets
import Quickshell.Services.Mpris
import QtQuick
import QtQuick.Effects

FocusScope {
    id: view
    property string password
    property string status
    signal typed(string text)
    signal submit()
    property string wallpaper: ""
    focus: true

    readonly property var player: {
        const score = p => (p.isPlaying ? 4 : 0) + (p.trackArtUrl ? 2 : 0) + (p.trackArtist ? 1 : 0)
        return Mpris.players.values.reduce((best, p) => !best || score(p) > score(best) ? p : best, null)
    }

    SystemClock { id: clock; precision: SystemClock.Minutes }
    Lyrics { id: lyrics; player: view.player }

    // текущие обои: HyDE, JaKooLit или то, что показывает swww/awww
    Process {
        running: true
        // сначала то, что сейчас на экране (awww/swww), файлы сборок только про запас
        command: ["sh", "-c", "p=$({ awww query || swww query; } 2>/dev/null | sed -n 's/.*image: //p' | head -n1); if [ ! -f \"$p\" ]; then for f in \"$HOME/.cache/hyde/wall.set\" \"$HOME/.config/rofi/.current_wallpaper\"; do [ -f \"$f\" ] && { p=$(readlink -f \"$f\"); break; }; done; fi; echo \"$p\""]
        stdout: StdioCollector { onStreamFinished: if (text.trim()) view.wallpaper = "file://" + text.trim() }
    }

    Rectangle { anchors.fill: parent; color: "#15151c" }
    Image {
        id: bg
        anchors.fill: parent
        source: view.wallpaper
        fillMode: Image.PreserveAspectCrop
        visible: false
    }
    MultiEffect { anchors.fill: bg; source: bg; blurEnabled: true; blur: 1.0; blurMax: 48; brightness: -0.25; autoPaddingEnabled: false; colorization: 0.25; colorizationColor: pal.base2 }

    Pal { id: pal }

    component Glass: Rectangle {
        gradient: Gradient { GradientStop { position: 0; color: pal.fade(pal.base, 0.6) } GradientStop { position: 1; color: pal.fade(pal.base2, 0.6) } }
        border.color: pal.border
        border.width: 1.5
    }

    // часы и дата
    Column {
        anchors.horizontalCenter: parent.horizontalCenter
        y: parent.height * 0.08
        Label {
            anchors.horizontalCenter: parent.horizontalCenter
            text: Qt.formatDateTime(clock.date, "HH:mm")
            font.pixelSize: view.height * 0.15
            font.bold: true
        }
        Label {
            anchors.horizontalCenter: parent.horizontalCenter
            text: clock.date.toLocaleDateString(Qt.locale("ru_RU"), "dddd, d MMMM")
            font.pixelSize: 20
        }
    }

    // аватарка и пароль
    Column {
        anchors.centerIn: parent
        anchors.verticalCenterOffset: parent.height * 0.04
        spacing: 16

        ClippingRectangle {
            anchors.horizontalCenter: parent.horizontalCenter
            width: 130
            height: 130
            radius: 65
            color: "#33ffffff"
            border.color: pal.border
            border.width: 3
            Label { anchors.centerIn: parent; text: "\uf007"; font.pixelSize: 48 }
            Image {
                anchors.fill: parent
                source: "file://" + Quickshell.env("HOME") + "/Autor.jpg"   // твоя аватарка
                fillMode: Image.PreserveAspectCrop
            }
        }
        Glass {
            width: 300
            height: 48
            radius: 24
            TextInput {
                anchors.fill: parent
                anchors.leftMargin: 52
                anchors.rightMargin: 52
                focus: true
                echoMode: TextInput.Password
                horizontalAlignment: Text.AlignHCenter
                verticalAlignment: Text.AlignVCenter
                color: "#ffffff"
                font.pixelSize: 18
                clip: true
                text: view.password
                onTextEdited: view.typed(text)
                onAccepted: view.submit()
            }
            Label { anchors.centerIn: parent; visible: view.password === ""; text: "Пароль"; opacity: 0.6 }
            KbLayout { x: 18; anchors.verticalCenter: parent.verticalCenter }
        }
        Label { anchors.horizontalCenter: parent.horizontalCenter; text: view.status; height: 18 }
    }

    // песня: крупная строка на фоне и тонкая пилюля под ней
    Column {
        visible: view.player !== null && view.player.trackTitle !== ""
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 36
        spacing: 18

        Karaoke {
            anchors.horizontalCenter: parent.horizontalCenter
            visible: lyrics.found
            line: lyrics.current
            progress: lyrics.progress
            maxWidth: view.width * 0.8
            size: 24
        }

        Item {
            anchors.horizontalCenter: parent.horizontalCenter
            width: row.width
            height: 64

            Row {
                id: row
                anchors.verticalCenter: parent.verticalCenter
                spacing: 14

                ClippingRectangle {
                    width: 60
                    height: 60
                    radius: 30
                    color: "#33ffffff"
                    Label { anchors.centerIn: parent; text: "\uf001" }
                    Image { anchors.fill: parent; source: view.player?.trackArtUrl ?? ""; fillMode: Image.PreserveAspectCrop }
                }
                Label {
                    anchors.verticalCenter: parent.verticalCenter
                    width: Math.min(implicitWidth, 320)
                    elide: Text.ElideRight
                    textFormat: Text.PlainText
                    font.pixelSize: 16
                    font.bold: true
                    style: Text.Raised
                    styleColor: "#aa000000"
                    // название без хвоста "| YouTube Music" и автор в одну строку
                    text: (view.player?.trackTitle ?? "").replace(/\s*[|\-–—]\s*YouTube( Music)?\s*$/i, "")
                          + (view.player?.trackArtist ? "  ·  " + view.player.trackArtist : "")
                }
                Repeater {
                    model: ["prev", "play", "next"]
                    Label {
                        required property string modelData
                        anchors.verticalCenter: parent.verticalCenter
                        font.pixelSize: 20
                        style: Text.Raised
                        styleColor: "#aa000000"
                        text: modelData === "prev" ? "\uf048" : modelData === "next" ? "\uf051" : view.player?.isPlaying ? "\uf04c" : "\uf04b"
                        MouseArea {
                            anchors.fill: parent
                            anchors.margins: -7
                            onClicked: {
                                if (parent.modelData === "prev") view.player?.previous()
                                else if (parent.modelData === "next") view.player?.next()
                                else view.player?.togglePlaying()
                            }
                        }
                    }
                }
            }
        }
    }
}
