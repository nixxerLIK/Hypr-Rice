// Alt+Tab: Tab листает рабочие столы, отпустил Alt и ты там
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland
import Quickshell.Widgets
import QtQuick

PanelWindow {
    id: win
    property bool open: false
    property int selected: 0
    readonly property var spaces: Array.from(Hyprland.workspaces.values).filter(w => w.id > 0).sort((a, b) => a.id - b.id)

    function step(n) {
        if (!open) {
            Hyprland.refreshToplevels()
            selected = Math.max(0, spaces.findIndex(w => w.id === Hyprland.focusedWorkspace?.id))
            open = true
        }
        selected = (selected + n + spaces.length) % spaces.length
    }
    function commit() {
        if (!open) return
        open = false
        const id = spaces[selected]?.id
        if (id) Quickshell.execDetached(["hyprctl", "dispatch", "hl.dsp.focus({ workspace = " + id + " })"])
    }
    IpcHandler {
        target: "overview"
        function next(): void { win.step(1) }
        function prev(): void { win.step(-1) }
        function commit(): void { win.commit() }
    }

    WlrLayershell.layer: WlrLayer.Overlay
    exclusionMode: ExclusionMode.Ignore
    anchors { top: true; bottom: true; left: true; right: true }
    color: "#77000000"
    visible: open

    Flow {
        anchors.centerIn: parent
        width: Math.min(parent.width - 80, Math.max(1, win.spaces.length) * 296)
        spacing: 16

        Repeater {
            model: win.spaces

            Rectangle {
                id: card
                required property var modelData
                required property int index
                readonly property bool active: win.selected === index
                readonly property real k: 260 / (win.screen?.width ?? 1280)   // масштаб миниатюры
                width: 280
                height: (win.screen?.height ?? 720) * k + 44
                radius: 22
                color: active ? "#66ffffff" : "#aa000000"
                border.color: Config.s.border
                border.width: active ? 3 : 1

                Label { x: 14; y: 10; text: "Стол " + card.modelData.id; font.bold: true }
                Item {
                    x: 10; y: 34; width: 260; height: (win.screen?.height ?? 720) * card.k
                    clip: true
                    Repeater {
                        model: card.modelData.toplevels
                        Rectangle {
                            required property var modelData
                            readonly property var info: modelData.lastIpcObject
                            x: ((info?.at?.[0] ?? 0) - (win.screen?.x ?? 0)) * card.k
                            y: ((info?.at?.[1] ?? 0) - (win.screen?.y ?? 0)) * card.k
                            width: (info?.size?.[0] ?? 0) * card.k
                            height: (info?.size?.[1] ?? 0) * card.k
                            radius: 8
                            color: "#44ffffff"
                            border.color: "#aaffffff"
                            IconImage {
                                anchors.centerIn: parent
                                implicitSize: Math.min(36, parent.width - 4)
                                source: Quickshell.iconPath(DesktopEntries.heuristicLookup(parent.info?.class ?? "")?.icon ?? parent.info?.class ?? "", "application-x-executable")
                            }
                        }
                    }
                }
                MouseArea { anchors.fill: parent; onClicked: { win.selected = card.index; win.commit() } }
            }
        }
    }
}
