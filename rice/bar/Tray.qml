// Трей: ЛКМ открывает приложение, ПКМ меню, средняя кнопка сворачивает в стрелочку
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import Quickshell.Widgets
import Quickshell.Services.SystemTray
import QtQuick

Row {
    spacing: 12
    // свёрнут или нет, запоминается в файле
    property alias collapsed: saved.collapsed

    FileView {
        path: Quickshell.statePath("tray.json")
        blockLoading: true
        printErrors: false
        onAdapterUpdated: writeAdapter()

        JsonAdapter {
            id: saved
            property bool collapsed: false
        }
    }

    // стрелочка вместо свёрнутого трея
    Label {
        visible: parent.collapsed
        text: "\uf053"
        font.pixelSize: 14
        MouseArea {
            anchors.fill: parent
            anchors.margins: -10
            cursorShape: Qt.PointingHandCursor
            onClicked: parent.parent.collapsed = false
        }
    }

    // если окно приложения уже открыто, переключаемся на него
    function focusWindow(item) {
        const key = (item.title || item.tooltipTitle || item.id).toLowerCase().split(/[ _-]/)[0]
        if (key.length < 3 || key === "chrome") return false
        const found = Hyprland.toplevels.values.find(t => (t.wayland?.appId ?? "").toLowerCase().includes(key))
        found?.wayland.activate()
        return !!found
    }

    Repeater {
        model: SystemTray.items

        IconImage {
            id: icon
            required property var modelData
            visible: !icon.parent?.collapsed
            implicitSize: 18
            source: modelData.icon

            MouseArea {
                anchors.fill: parent
                anchors.margins: -6
                cursorShape: Qt.PointingHandCursor
                acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
                onClicked: mouse => {
                    const item = icon.modelData
                    if (mouse.button === Qt.MiddleButton) icon.parent.collapsed = true   // свернуть трей
                    else if (mouse.button === Qt.RightButton || item.onlyMenu) {
                        if (item.hasMenu) Ui.openTray(item.menu, icon.mapToItem(null, 9, 0).x + 8)
                    } else if (!icon.parent.focusWindow(item)) item.activate()
                }
                onWheel: wheel => icon.modelData.scroll(wheel.angleDelta.y, false)
            }
        }
    }
}
