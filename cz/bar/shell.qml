// Точка входа: запускает бар
import Quickshell

ShellRoot {
    Bar {}
    WallColors {}
    Island {}     // идёт после бара, поэтому лежит поверх него
    Popups {}
    Center {}
    Calendar {}
    TrayMenu {}
}
