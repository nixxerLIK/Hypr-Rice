// Меню выключения. Мышь или стрелки + Enter, Esc закрывает
import Quickshell
import Quickshell.Wayland
import QtQuick

ShellRoot {
    PanelWindow {
        id: win
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.namespace: "power-menu"
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
        exclusionMode: ExclusionMode.Ignore
        anchors { top: true; bottom: true; left: true; right: true }
        color: "transparent"
        BackgroundEffect.blurRegion: Region { item: shade }

        property int selected: 0
        property int armed: -1      // какая кнопка ждёт подтверждения

        // ask: спросить ещё раз перед действием
        readonly property var actions: [
            { icon: "\uf023", name: "Блокировка", ask: false, cmd: ["loginctl", "lock-session"] },
            { icon: "\uf2f5", name: "Выйти", ask: true, cmd: ["sh", "-c", "uwsm stop || loginctl terminate-session \"$XDG_SESSION_ID\""] },
            { icon: "\uf186", name: "Сон", ask: false, cmd: ["systemctl", "suspend"] },
            { icon: "\uf011", name: "Выключить", ask: true, cmd: ["systemctl", "poweroff"] },
            { icon: "\uf2dc", name: "Гибернация", ask: true, cmd: ["systemctl", "hibernate"] },
            { icon: "\uf021", name: "Перезагрузка", ask: true, cmd: ["systemctl", "reboot"] }
        ]

        function move(step) {
            selected = (selected + step + actions.length) % actions.length
            armed = -1
        }
        function run(i) {
            selected = i
            if (actions[i].ask && armed !== i) { armed = i; return }
            Quickshell.execDetached(actions[i].cmd)
            Qt.quit()
        }

        Rectangle {
            id: shade
            anchors.fill: parent
            color: "#99000000"
            focus: true
            Keys.onEscapePressed: Qt.quit()
            Keys.onLeftPressed: win.move(-1)
            Keys.onRightPressed: win.move(1)
            Keys.onReturnPressed: win.run(win.selected)
            Keys.onEnterPressed: win.run(win.selected)
            MouseArea { anchors.fill: parent; onClicked: Qt.quit() }

            // плавное появление
            NumberAnimation on opacity { from: 0; to: 1; duration: 200 }

            Row {
                anchors.centerIn: parent
                spacing: 24
                NumberAnimation on scale { from: 0.85; to: 1; duration: 280; easing.type: Easing.OutBack }

                Repeater {
                    model: win.actions

                    Column {
                        id: item
                        required property int index
                        required property var modelData
                        readonly property bool active: win.selected === index
                        readonly property bool waiting: win.armed === index
                        spacing: 14

                        Rectangle {
                            anchors.horizontalCenter: parent.horizontalCenter
                            width: 110
                            height: 110
                            radius: 55
                            color: item.waiting ? "#ccd9434e" : item.active ? "#55ffffff" : "#66000000"
                            border.color: "#ffffff"
                            border.width: item.active ? 3 : 1.5
                            scale: item.active ? 1.1 : 1
                            Behavior on scale { NumberAnimation { duration: 150 } }
                            Behavior on color { ColorAnimation { duration: 150 } }

                            Text {
                                anchors.centerIn: parent
                                text: item.modelData.icon
                                color: "#ffffff"
                                font.family: "JetBrainsMono Nerd Font"
                                font.pixelSize: 36
                            }
                            MouseArea {
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onEntered: if (win.selected !== item.index) { win.selected = item.index; win.armed = -1 }
                                onClicked: win.run(item.index)
                            }
                        }
                        Text {
                            width: 130
                            horizontalAlignment: Text.AlignHCenter
                            text: item.waiting ? "Точно?" : item.modelData.name
                            color: "#ffffff"
                            font.family: "JetBrainsMono Nerd Font"
                            font.pixelSize: 14
                        }
                    }
                }
            }
        }
    }
}
