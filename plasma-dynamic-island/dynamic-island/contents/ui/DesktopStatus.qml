pragma ComponentBehavior: Bound
import QtQuick

Item {
    id: root
    property var islandRoot
    readonly property var audio: audioLoader.item
    readonly property var battery: batteryLoader.item
    readonly property var brightness: brightnessLoader.item
    property bool initialized: false
    Loader {
        id: audioLoader
        source: "AudioSource.qml"
    }
    Loader {
        id: batteryLoader
        source: "BatterySource.qml"
    }
    Loader {
        id: brightnessLoader
        source: "BrightnessSource.qml"
    }
    Timer {
        interval: 2500
        running: true
        onTriggered: root.initialized = true
    }
    function announce(text) {
        if (initialized && islandRoot)
            islandRoot.showTransient(text);
    }
    Connections {
        target: root.audio
        function onOutputNameChanged() {
            if (root.audio && root.audio.available && root.audio.outputName)
                root.announce("Audio: " + root.audio.outputName);
        }
        function onInputNameChanged() {
            if (root.audio && root.audio.microphoneAvailable && root.audio.inputName)
                root.announce("Mic: " + root.audio.inputName);
        }
        function onPercentChanged() {
            if (root.audio.available)
                root.announce("Volume " + root.audio.percent + "%");
        }
        function onMutedChanged() {
            if (root.audio.available)
                root.announce(root.audio.muted ? "Sound muted" : "Sound on");
        }
        function onMicrophonePercentChanged() {
            if (root.audio.microphoneAvailable)
                root.announce("Microphone " + root.audio.microphonePercent + "%");
        }
        function onMicrophoneMutedChanged() {
            if (root.audio.microphoneAvailable)
                root.announce(root.audio.microphoneMuted ? "Microphone muted" : "Microphone on");
        }
    }
    Connections {
        target: root.battery
        function onPluggedInChanged() {
            if (root.battery.available)
                root.announce((root.battery.pluggedIn ? "Power connected · " : "On battery · ") + root.battery.percent + "%");
        }
        function onPercentChanged() {
            if (root.battery.available && !root.battery.pluggedIn && root.battery.percent <= 20 && root.battery.percent % 5 === 0)
                root.announce("Low battery · " + root.battery.percent + "%");
        }
    }
    // These delegates remain alive when the popup is closed, so hardware keys
    // update the compact island as well as the sliders.
    Instantiator {
        model: root.brightness ? root.brightness.displays : null
        delegate: QtObject {
            required property int brightness
            required property int maxBrightness
            onBrightnessChanged: if (maxBrightness > 0)
                root.announce("Brightness " + Math.round(brightness / maxBrightness * 100) + "%")
        }
    }
}
