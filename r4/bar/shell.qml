// Точка входа: запускает бар
import Quickshell

ShellRoot {
    Component.onCompleted: Saver.start()
    Overview {}
    Bar {}
    WallColors {}
    Island {}     // идёт после бара, поэтому лежит поверх него
    Popups {}
    Center {}
    Control {}
    Calendar {}
    TrayMenu {}
}
