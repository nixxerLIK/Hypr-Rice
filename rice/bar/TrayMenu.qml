// Своё меню для значков трея (по правому клику)
import Quickshell
import QtQuick

PanelWindow {
    anchors { top: true; bottom: true; left: true; right: true }
    exclusiveZone: 0
    color: "transparent"
    visible: Ui.trayStack.length > 0

    QsMenuOpener { id: opener; menu: Ui.trayStack[Ui.trayStack.length - 1] ?? null }
    MouseArea { anchors.fill: parent; onClicked: Ui.trayStack = [] }

    Rectangle {
        x: Math.max(8, Math.min(parent.width - width - 8, Ui.trayX - width / 2))
        y: 8
        width: 260
        height: list.implicitHeight + 16
        radius: 18
        color: Config.menuFill
        border.color: Config.s.border
        border.width: 1.5
        MouseArea { anchors.fill: parent }

        component Entry: Rectangle {
            property alias text: label.text
            signal clicked()
            width: 244
            height: 28
            radius: 10
            color: area.containsMouse && enabled ? "#33ffffff" : "transparent"
            Label {
                id: label
                x: 10
                width: parent.width - 20
                anchors.verticalCenter: parent.verticalCenter
                elide: Text.ElideRight
                textFormat: Text.PlainText
                opacity: parent.enabled ? 1 : 0.5
            }
            MouseArea { id: area; anchors.fill: parent; hoverEnabled: true; onClicked: parent.clicked() }
        }

        Column {
            id: list
            x: 8
            y: 8

            Entry { visible: Ui.trayStack.length > 1; text: "‹ назад"; onClicked: Ui.trayStack = Ui.trayStack.slice(0, -1) }

            Repeater {
                model: opener.children

                Item {
                    id: row
                    required property var modelData
                    width: 244
                    height: modelData.isSeparator ? 9 : 28

                    Rectangle { visible: row.modelData.isSeparator; y: 4; width: parent.width; height: 1; color: "#66ffffff" }
                    Entry {
                        visible: !row.modelData.isSeparator
                        enabled: row.modelData.enabled
                        text: (row.modelData.checkState === Qt.Checked ? "✓ " : "") + row.modelData.text
                              + (row.modelData.hasChildren ? "  ›" : "")
                        onClicked: {
                            if (row.modelData.hasChildren) Ui.trayStack = [...Ui.trayStack, row.modelData]
                            else { row.modelData.triggered(); Ui.trayStack = [] }
                        }
                    }
                }
            }
        }
    }
}
