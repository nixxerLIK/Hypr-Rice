// Сердце уведомлений: принимает их от приложений и хранит историю
pragma Singleton
import Quickshell
import Quickshell.Services.Notifications
import QtQuick

Singleton {
    id: root
    property var history: []     // всё за сеанс, новые сверху
    property var popups: []      // то, что сейчас всплывает
    property int unread: 0
    property bool open: false
    property bool dnd: false      // не беспокоить: без всплывашек

    function toggle() { Ui.calendar = false; Ui.trayStack = []; open = !open; unread = 0; popups = [] }
    function hide(item) { popups = popups.filter(p => p !== item) }
    function clear() {
        history = history.slice(0, 8)   // остальные не видны, убираем сразу
        unread = 0
        popups = []
        sweep.start()
    }

    // убирает карточки по одной, чтобы каждая красиво уезжала
    Timer {
        id: sweep
        interval: 70
        repeat: true
        onTriggered: {
            root.history = root.history.slice(1)
            if (root.history.length === 0) {
                stop()
            }
        }
    }

    // значок приложения, которое прислало уведомление
    function appIcon(n) {
        if (n.appIcon.startsWith("/") || n.appIcon.startsWith("file:")) return n.appIcon
        const entry = DesktopEntries.heuristicLookup(n.desktopEntry || n.appName)
        return Quickshell.iconPath(n.appIcon || entry?.icon || "dialog-information", "dialog-information")
    }

    NotificationServer {
        id: server
        bodySupported: true
        imageSupported: true

        onNotification: n => {
            // n.tracked намеренно не включаем: иначе Discord молча обновляет старое
            // уведомление, и новые сообщения сюда не доходят
            const old = root.history.find(h => h.app === n.appName)
            const item = {
                app: n.appName,
                count: (old?.count ?? 0) + 1,
                icon: root.appIcon(n),
                title: n.summary,
                body: n.body,
                image: n.image,
                time: Qt.formatTime(new Date(), "HH:mm"),
                until: n.urgency === NotificationUrgency.Critical ? Infinity : Date.now() + 5000
            }
            root.history = [item, ...root.history.filter(h => h.app !== item.app)].slice(0, 200)
            if (!root.open) {
                if (!old || root.unread === 0) root.unread++
            }
            if (!root.open && !root.dnd) {
                root.popups = [item, ...root.popups.filter(h => h.app !== item.app)].slice(0, 4)
            }
        }
    }

    Timer {
        interval: 500
        repeat: true
        running: root.popups.length > 0
        onTriggered: {
            const left = root.popups.filter(p => p.until > Date.now())
            if (left.length !== root.popups.length) root.popups = left
        }
    }
}
