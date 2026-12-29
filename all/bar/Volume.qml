// Громкость: колёсико меняет, клик выключает звук
import Quickshell.Services.Pipewire
import QtQuick

Label {
    readonly property var sink: Pipewire.defaultAudioSink
    PwObjectTracker { objects: [Pipewire.defaultAudioSink] }

    text: (sink?.audio?.muted ? "\uf026  " : "\uf028  ") + Math.round((sink?.audio?.volume ?? 0) * 100) + "%"

    MouseArea {
        anchors.fill: parent
        anchors.margins: -6
        onClicked: if (sink?.audio) sink.audio.muted = !sink.audio.muted
        onWheel: wheel => {
            if (sink?.audio)
                sink.audio.volume = Math.max(0, Math.min(1, sink.audio.volume + wheel.angleDelta.y / 2400))
        }
    }
}
