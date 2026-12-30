// Рабочие столы: номер и значки открытых на нём окон
import Quickshell
import Quickshell.Hyprland
import Quickshell.Widgets
import QtQuick

Row {
    spacing: 6
    Component.onCompleted: Hyprland.refreshToplevels()

    Repeater {
        model: [...Hyprland.workspaces.values].sort((a, b) => a.id - b.id)   // по порядку номеров

        Rectangle {
            id: ws
            required property var modelData
            readonly property bool active: modelData.id === Hyprland.focusedWorkspace?.id

            visible: modelData.id > 0          // скрываем special
            width: content.implicitWidth + 16
            height: 26
            radius: 13
            color: active ? "#44ffffff" : "transparent"

            // клик по всей плашке переключает стол
            MouseArea {
                anchors.fill: parent
                onClicked: Quickshell.execDetached(["sh", "-c",
                    "hyprctl dispatch 'hl.dsp.focus({ workspace = " + ws.modelData.id + " })' | grep -qx ok" +
                    " || hyprctl dispatch workspace " + ws.modelData.id])
            }

            Row {
                id: content
                anchors.centerIn: parent
                spacing: 6

                Label {
                    anchors.verticalCenter: parent.verticalCenter
                    text: ws.modelData.id
                    font.bold: true
                    opacity: ws.active ? 1 : 0.6
                }

                Repeater {
                    model: ws.modelData.toplevels

                    IconImage {
                        required property var modelData
                        readonly property string appId: modelData.wayland?.appId ?? ""
                        anchors.verticalCenter: parent.verticalCenter
                        implicitSize: 16
                        // ищем значок приложения, иначе общий значок программы
                        source: Quickshell.iconPath(
                            DesktopEntries.heuristicLookup(appId)?.icon ?? appId,
                            "application-x-executable")
                    }
                }
            }
        }
    }
}
