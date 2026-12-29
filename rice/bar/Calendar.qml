// Календарь: выпрыгивает из угла, месяцы листаются стрелками или колёсиком
import Quickshell
import QtQuick

PanelWindow {
    id: win
    anchors { top: true; bottom: true; left: true; right: true }
    exclusiveZone: 0
    color: "transparent"
    visible: Ui.calendar || panel.opacity > 0

    property date today: new Date()
    property int year: today.getFullYear()
    property int month: today.getMonth()
    readonly property int offset: (new Date(year, month, 1).getDay() + 6) % 7   // неделя с понедельника

    function shift(step) {
        const d = new Date(year, month + step, 1)
        year = d.getFullYear()
        month = d.getMonth()
        slide.from = step * 40
        flip.restart()
    }

    // при каждом открытии показываем текущий месяц
    Connections {
        target: Ui
        function onCalendarChanged() {
            if (!Ui.calendar) return
            win.today = new Date()
            win.year = win.today.getFullYear()
            win.month = win.today.getMonth()
        }
    }

    MouseArea { anchors.fill: parent; onClicked: Ui.calendar = false }

    Rectangle {
        id: panel
        anchors.right: parent.right
        anchors.rightMargin: 8
        y: 8
        width: 290
        height: 290
        radius: 18
        color: Config.menuFill
        border.color: Config.s.border
        border.width: 1.5
        clip: true

        transformOrigin: Item.TopRight
        opacity: Ui.calendar ? 1 : 0
        scale: Ui.calendar ? 1 : 0.6
        Behavior on opacity { NumberAnimation { duration: 180 } }
        Behavior on scale { NumberAnimation { duration: 300; easing.type: Easing.OutBack } }

        MouseArea {
            anchors.fill: parent
            onWheel: wheel => win.shift(wheel.angleDelta.y > 0 ? -1 : 1)
        }

        component Arrow: Label {
            signal clicked()
            font.pixelSize: 16
            y: 14
            MouseArea { anchors.fill: parent; anchors.margins: -10; onClicked: parent.clicked() }
        }
        Arrow { x: 20; onClicked: win.shift(-1); text: "\uf053" }
        Arrow { anchors.right: parent.right; anchors.rightMargin: 20; onClicked: win.shift(1); text: "\uf054" }
        Label {
            anchors.horizontalCenter: parent.horizontalCenter
            y: 15
            font.bold: true
            font.pixelSize: 15
            text: Qt.locale("ru_RU").standaloneMonthName(win.month) + " " + win.year
        }

        Grid {
            id: grid
            x: 12
            y: 48
            columns: 7

            Repeater {
                model: ["Пн", "Вт", "Ср", "Чт", "Пт", "Сб", "Вс"]
                Label {
                    required property string modelData
                    width: 38
                    height: 26
                    horizontalAlignment: Text.AlignHCenter
                    text: modelData
                    font.bold: true
                }
            }
            Repeater {
                model: 42
                Rectangle {
                    required property int index
                    readonly property date day: new Date(win.year, win.month, 1 - win.offset + index)
                    readonly property bool isToday: day.toDateString() === win.today.toDateString()
                    width: 38
                    height: 34
                    radius: 17
                    color: isToday ? "#ffffff" : "transparent"
                    Label {
                        anchors.centerIn: parent
                        text: parent.day.getDate()
                        color: parent.isToday ? "#333333" : "#ffffff"
                        opacity: parent.day.getMonth() === win.month ? 1 : 0.35
                    }
                }
            }
        }

        ParallelAnimation {
            id: flip
            NumberAnimation { id: slide; target: grid; property: "x"; to: 12; duration: 250; easing.type: Easing.OutCubic }
            NumberAnimation { target: grid; property: "opacity"; from: 0; to: 1; duration: 250 }
        }
    }
}
