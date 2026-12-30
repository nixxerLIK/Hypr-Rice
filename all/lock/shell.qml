// Экран блокировки. LOCK_TEST=1 открывает обычное окно для проверки
import Quickshell
import Quickshell.Wayland
import Quickshell.Services.Pam
import QtQuick

ShellRoot {
    id: root
    readonly property bool test: Quickshell.env("LOCK_TEST") === "1"
    property string password: ""
    property string error: ""
    property string pin: "7865"    // свой код; "" отключает его

    function open() {
        password = ""
        lock.locked = false
        Qt.quit()
    }

    function unlock() {
        if (!password || pam.active) return
        error = ""
        if (pin && password === pin) { open(); return }
        if (test) { password = ""; error = "Неверный пароль"; return }
        if (!pam.start()) error = "Не удалось запустить проверку пароля"
    }

    // пароль проверяет сама система (PAM), мы его нигде не храним
    PamContext {
        id: pam
        onPamMessage: if (responseRequired) respond(root.password)
        onCompleted: result => {
            root.password = ""
            if (result === PamResult.Success) root.open()
            else root.error = "Неверный пароль"
        }
    }

    WlSessionLock {
        id: lock
        locked: !root.test
        WlSessionLockSurface {
            LockView {
                anchors.fill: parent
                password: root.password
                status: pam.active ? "Проверяю…" : root.error
                onTyped: text => root.password = text
                onSubmit: root.unlock()
            }
        }
    }

    LazyLoader {
        active: root.test
        FloatingWindow {
            implicitWidth: 1100
            implicitHeight: 700
            onVisibleChanged: if (!visible) Qt.quit()
            LockView {
                anchors.fill: parent
                password: root.password
                status: root.error
                onTyped: text => root.password = text
                onSubmit: root.unlock()
                Keys.onEscapePressed: Qt.quit()
            }
        }
    }
}
