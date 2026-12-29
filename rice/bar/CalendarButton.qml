// Значок календаря в панели
import QtQuick

Label {
    text: "\uf073"

    MouseArea {
        anchors.fill: parent
        anchors.margins: -8
        cursorShape: Qt.PointingHandCursor
        onClicked: Ui.toggleCalendar()
    }
}
