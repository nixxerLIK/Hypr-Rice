// Что сейчас открыто: календарь или меню трея
pragma Singleton
import Quickshell
import QtQuick

Singleton {
    property real gapStart: 0      // где кончаются левые пилюли
    property real gapEnd: 0        // где начинаются правые
    property bool compact: false   // панели тесно
    readonly property real gap: gapEnd - gapStart

    // два порога, чтобы панель не мигала туда-сюда
    onGapChanged: {
        if (gapEnd > 0 && gap < 160) compact = true
        else if (gap > 340) compact = false
    }

    property bool calendar: false
    property bool summary: false
    property bool control: false
    function toggleControl() { Notifs.open = false; calendar = false; trayStack = []; control = !control }
    property var trayStack: []     // меню и открытые в нём подменю
    property real trayX: 0         // где стоит значок

    function toggleCalendar() { Notifs.open = false; trayStack = []; control = false; calendar = !calendar }
    function openTray(menu, x) { Notifs.open = false; calendar = false; trayX = x; trayStack = [menu] }
}
