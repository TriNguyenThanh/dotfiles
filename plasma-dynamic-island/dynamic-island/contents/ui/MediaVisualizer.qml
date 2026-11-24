import QtQuick 2.15
import org.kde.plasma.private.volume as Audio

// Six-bar real-time audio visualizer synchronized with live output sink volume.
// If PulseAudio / PipeWire VolumeMonitor is unavailable, falls back gracefully.
Row {
    id: visualizer

    property bool active: false
    visible: active
    spacing: 3
    height: 22

    property var targetSink: null
    readonly property var effectiveSink: targetSink || ((typeof Audio !== "undefined" && Audio.PreferredDevice) ? Audio.PreferredDevice.sink : (typeof Audio !== "undefined" && Audio.Server ? Audio.Server.defaultSink : null))

    Audio.VolumeMonitor {
        id: monitor
        target: visualizer.visible ? visualizer.effectiveSink : null
    }

    readonly property bool hasAudio: monitor.available && monitor.target !== null
    property real phase: 0
    property real smoothedEnergy: 0

    Timer {
        interval: 30
        running: visualizer.visible
        repeat: true
        onTriggered: {
            visualizer.phase += 0.2
            var raw = visualizer.hasAudio ? Math.min(1.0, Math.max(0.0, monitor.volume)) : 0.5
            // When silent or audio paused, smoothly decay to flat resting state
            var target = raw > 0.005 ? Math.pow(raw, 0.55) : 0.0
            if (target > visualizer.smoothedEnergy) {
                visualizer.smoothedEnergy = visualizer.smoothedEnergy * 0.35 + target * 0.65
            } else {
                visualizer.smoothedEnergy = visualizer.smoothedEnergy * 0.82 + target * 0.18
            }
        }
    }

    readonly property var barWeights: [0.75, 1.0, 0.85, 0.95, 0.70, 0.80]
    readonly property var barFrequencies: [1.3, 2.1, 1.7, 2.7, 2.2, 1.5]

    Repeater {
        id: barRepeater
        model: 6
        Rectangle {
            required property int index
            width: 3
            radius: 1.5
            anchors.verticalCenter: parent.verticalCenter
            readonly property real wave: 0.35 + 0.65 * Math.abs(Math.sin(visualizer.phase * visualizer.barFrequencies[index] + index * 0.9))
            readonly property real barEnergy: visualizer.smoothedEnergy * visualizer.barWeights[index] * wave
            height: Math.max(4, Math.min(18, 4 + 14 * barEnergy))
            color: Qt.hsla(((index * 38 + 265) % 360) / 360, 0.72, 0.68, 0.95)
        }
    }
}
