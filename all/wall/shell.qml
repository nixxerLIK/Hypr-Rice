// Выбор обоев. Клик или стрелки + Enter ставит, Esc закрывает
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Widgets
import QtQuick

ShellRoot {
    Pal { id: pal }
    PanelWindow {
        id: win
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.namespace: "wall-menu"
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
        exclusionMode: ExclusionMode.Ignore
        anchors { top: true; bottom: true; left: true; right: true }
        color: "transparent"
        BackgroundEffect.blurRegion: Region { item: shade }

        property var all: []                 // { path, group }
        property var groups: ["Все"]
        property string group: "Все"
        readonly property var shown: group === "Все" ? all : all.filter(w => w.group === group)

        // ставим через HyDE, чтобы он запомнил обои и подобрал цвета
        function apply(path) {
            Quickshell.execDetached(["sh", "-c",
                "hyde-shell wallpaper --global -s \"$1\"; sleep 3; pkill -x waybar", "sh", path])
            Qt.quit()
        }

        // картинки из всех тем HyDE и из твоих папок
        Process {
            running: true
            command: ["sh", "-c", "find -L \"$HOME/.config/hyde/themes\"/*/wallpapers \"$HOME/Pictures\" \"$HOME/Картинки\" -maxdepth 1 -type f \\( -iname '*.jpg' -o -iname '*.jpeg' -o -iname '*.png' -o -iname '*.webp' \\) 2>/dev/null | sort"]
            stdout: StdioCollector {
                onStreamFinished: {
                    const list = text.split("\n").filter(p => p).map(path => {
                        const theme = path.match(/\/hyde\/themes\/([^\/]+)\//)
                        return { path: path, group: theme ? theme[1] : "Мои" }
                    })
                    win.all = list
                    win.groups = ["Все", ...new Set(list.map(w => w.group))]
                }
            }
        }

        Rectangle {
            id: shade
            anchors.fill: parent
            color: "#99000000"
            MouseArea { anchors.fill: parent; onClicked: Qt.quit() }
            NumberAnimation on opacity { from: 0; to: 1; duration: 200 }

            Rectangle {
                anchors.centerIn: parent
                width: Math.min(parent.width - 80, 1000)
                height: Math.min(parent.height - 80, 620)
                radius: 28
                gradient: Gradient { GradientStop { position: 0; color: pal.fade(pal.base, 0.85) } GradientStop { position: 1; color: pal.fade(pal.base2, 0.85) } }
                border.color: pal.border
                border.width: 1.5
                NumberAnimation on scale { from: 0.9; to: 1; duration: 260; easing.type: Easing.OutBack }
                MouseArea { anchors.fill: parent }

                Flow {
                    id: tabs
                    x: 20
                    y: 18
                    width: parent.width - 40
                    spacing: 8
                    Repeater {
                        model: win.groups
                        Rectangle {
                            required property string modelData
                            width: label.implicitWidth + 24
                            height: 30
                            radius: 15
                            color: win.group === modelData ? "#66ffffff" : "#22ffffff"
                            Text {
                                id: label
                                anchors.centerIn: parent
                                text: parent.modelData
                                color: "#ffffff"
                                font.family: "JetBrainsMono Nerd Font"
                                font.pixelSize: 12
                            }
                            MouseArea {
                                anchors.fill: parent
                                onClicked: { win.group = parent.modelData; grid.currentIndex = 0; grid.forceActiveFocus() }
                            }
                        }
                    }
                }

                GridView {
                    id: grid
                    anchors.fill: parent
                    anchors.margins: 14
                    anchors.topMargin: tabs.height + 32
                    clip: true
                    focus: true
                    cellWidth: Math.floor(width / 4)
                    cellHeight: Math.round(cellWidth * 0.6)
                    model: win.shown
                    Keys.onEscapePressed: Qt.quit()
                    Keys.onReturnPressed: if (win.shown[currentIndex]) win.apply(win.shown[currentIndex].path)
                    Keys.onEnterPressed: if (win.shown[currentIndex]) win.apply(win.shown[currentIndex].path)

                    delegate: Item {
                        id: cell
                        required property int index
                        required property var modelData
                        readonly property bool active: GridView.isCurrentItem
                        width: grid.cellWidth
                        height: grid.cellHeight

                        ClippingRectangle {
                            anchors.fill: parent
                            anchors.margins: 6
                            radius: 16
                            color: "#33ffffff"
                            border.color: pal.border
                            border.width: cell.active ? 3 : 0
                            scale: cell.active ? 1.03 : 1
                            Behavior on scale { NumberAnimation { duration: 140 } }

                            Image {
                                anchors.fill: parent
                                source: "file://" + encodeURI(cell.modelData.path).replace(/#/g, "%23")
                                sourceSize.width: 420
                                fillMode: Image.PreserveAspectCrop
                                asynchronous: true
                            }
                        }
                        MouseArea {
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onEntered: grid.currentIndex = cell.index
                            onClicked: win.apply(cell.modelData.path)
                        }
                    }
                }
            }
        }
    }
}
