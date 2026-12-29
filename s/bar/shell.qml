// Точка входа: запускает бар
import Quickshell
import QtQuick

ShellRoot {
    Component.onCompleted: { Saver.start(); Tracker.start() }
    Overview {}
    Summary {}
    Snow {}
    Bar {}
    WallColors {}
    Island {}     // идёт после бара, поэтому лежит поверх него
    Popups {}
    Center {}
    Control {}
    Calendar {}
    TrayMenu {}
}
