// Часы
import Quickshell
import QtQuick

Label {
    SystemClock { id: clock; precision: SystemClock.Minutes }
    text: Qt.formatDateTime(clock.date, "HH:mm")
    font.pixelSize: 14
    font.bold: true
}
