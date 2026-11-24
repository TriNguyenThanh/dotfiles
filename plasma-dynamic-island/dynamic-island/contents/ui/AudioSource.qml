import QtQuick
import org.kde.plasma.private.volume as Audio

Item {
    id: root

    // Track the default output and input independently, including hotplug.
    Audio.SinkModel { id: sinks }
    Audio.SourceModel { id: sources }

    property int refreshTrigger: 0

    Connections {
        target: sinks
        function onRowsInserted() { root.refreshTrigger++ }
        function onRowsRemoved() { root.refreshTrigger++ }
        function onModelReset() { root.refreshTrigger++ }
        function onDataChanged() { root.refreshTrigger++ }
    }
    Connections {
        target: sources
        function onRowsInserted() { root.refreshTrigger++ }
        function onRowsRemoved() { root.refreshTrigger++ }
        function onModelReset() { root.refreshTrigger++ }
        function onDataChanged() { root.refreshTrigger++ }
    }

    readonly property var preferredSink: (typeof Audio !== "undefined" && Audio.PreferredDevice) ? Audio.PreferredDevice.sink : null
    readonly property var preferredSource: (typeof Audio !== "undefined" && Audio.PreferredDevice) ? Audio.PreferredDevice.source : null

    readonly property var sink: preferredSink !== null && preferredSink !== undefined ? preferredSink : (typeof Audio !== "undefined" && Audio.Server ? Audio.Server.defaultSink : null)
    readonly property bool available: sink !== null && sink !== undefined
    readonly property bool writable: available && sink.volumeWritable
    readonly property int percent: available ? Math.round(sink.volume / Audio.PulseAudio.NormalVolume * 100) : 0
    readonly property bool muted: available && sink.muted

    readonly property var microphone: preferredSource !== null && preferredSource !== undefined ? preferredSource : (typeof Audio !== "undefined" && Audio.Server ? Audio.Server.defaultSource : null)
    readonly property bool microphoneAvailable: microphone !== null && microphone !== undefined
    readonly property bool microphoneWritable: microphoneAvailable && microphone.volumeWritable
    readonly property int microphonePercent: microphoneAvailable ? Math.round(microphone.volume / Audio.PulseAudio.NormalVolume * 100) : 0
    readonly property bool microphoneMuted: microphoneAvailable && microphone.muted

    function getDeviceName(dev) {
        if (!dev) return ""
        var portName = ""
        if (dev.ports && dev.activePortIndex !== undefined && dev.activePortIndex >= 0 && dev.activePortIndex < dev.ports.length) {
            var port = dev.ports[dev.activePortIndex]
            if (port && port.description)
                portName = port.description
        }
        var desc = dev.description || dev.name || ""
        if (portName && desc) {
            if (desc.toLowerCase().indexOf(portName.toLowerCase()) === -1)
                return desc + " (" + portName + ")"
            return desc
        }
        return desc || portName
    }

    readonly property int sinkPortIndex: (available && sink.activePortIndex !== undefined) ? sink.activePortIndex : -1
    readonly property string outputName: {
        var _ = sinkPortIndex
        return available ? (getDeviceName(sink) || "Speaker") : "Speaker"
    }

    readonly property int sourcePortIndex: (microphoneAvailable && microphone.activePortIndex !== undefined) ? microphone.activePortIndex : -1
    readonly property string inputName: {
        var _ = sourcePortIndex
        return microphoneAvailable ? (getDeviceName(microphone) || "Microphone") : "Microphone"
    }

    readonly property var outputDevices: {
        var _ = refreshTrigger + sinkPortIndex + (available && sink.default ? 1 : 0)
        return getOutputDevices()
    }

    readonly property var inputDevices: {
        var _ = refreshTrigger + sourcePortIndex + (microphoneAvailable && microphone.default ? 1 : 0)
        return getInputDevices()
    }

    function getOutputDevices() {
        var rolePulseObject = Qt.UserRole + 1
        var outList = []
        if (typeof Audio === "undefined" || !sinks)
            return outList
        for (var i = 0; i < sinks.count; i++) {
            var pulseObj = sinks.data(sinks.index(i, 0), rolePulseObject)
            if (!pulseObj)
                continue
            var ports = pulseObj.ports || []
            if (ports.length > 1) {
                for (var p = 0; p < ports.length; p++) {
                    var port = ports[p]
                    var pName = port.description || port.name || ("Port " + (p + 1))
                    outList.push({
                        device: pulseObj,
                        name: (pulseObj.description || pulseObj.name) + " (" + pName + ")",
                        portIndex: p,
                        isActive: (pulseObj.default === true || pulseObj === root.sink) && pulseObj.activePortIndex === p
                    })
                }
            } else {
                var pDesc = (ports.length === 1 && ports[0].description) ? (" (" + ports[0].description + ")") : ""
                outList.push({
                    device: pulseObj,
                    name: (pulseObj.description || pulseObj.name) + pDesc,
                    portIndex: ports.length === 1 ? 0 : -1,
                    isActive: (pulseObj.default === true || pulseObj === root.sink)
                })
            }
        }
        return outList
    }

    function getInputDevices() {
        var rolePulseObject = Qt.UserRole + 1
        var inList = []
        if (typeof Audio === "undefined" || !sources)
            return inList
        for (var j = 0; j < sources.count; j++) {
            var pulseObj = sources.data(sources.index(j, 0), rolePulseObject)
            if (!pulseObj)
                continue
            var ports = pulseObj.ports || []
            if (ports.length > 1) {
                for (var p = 0; p < ports.length; p++) {
                    var port = ports[p]
                    var pName = port.description || port.name || ("Port " + (p + 1))
                    inList.push({
                        device: pulseObj,
                        name: (pulseObj.description || pulseObj.name) + " (" + pName + ")",
                        portIndex: p,
                        isActive: (pulseObj.default === true || pulseObj === root.microphone) && pulseObj.activePortIndex === p
                    })
                }
            } else {
                var pDesc = (ports.length === 1 && ports[0].description) ? (" (" + ports[0].description + ")") : ""
                inList.push({
                    device: pulseObj,
                    name: (pulseObj.description || pulseObj.name) + pDesc,
                    portIndex: ports.length === 1 ? 0 : -1,
                    isActive: (pulseObj.default === true || pulseObj === root.microphone)
                })
            }
        }
        return inList
    }

    function activateOutputDevice(index) {
        var list = outputDevices
        if (index < 0 || index >= list.length)
            return
        var target = list[index]
        if (!target || !target.device)
            return
        if (target.portIndex >= 0 && target.device.activePortIndex !== target.portIndex) {
            target.device.activePortIndex = target.portIndex
        }
        if (!target.device.default) {
            target.device.default = true
        }
        if (typeof target.device.switchStreams === "function") {
            target.device.switchStreams()
        }
        root.refreshTrigger++
    }

    function activateInputDevice(index) {
        var list = inputDevices
        if (index < 0 || index >= list.length)
            return
        var target = list[index]
        if (!target || !target.device)
            return
        if (target.portIndex >= 0 && target.device.activePortIndex !== target.portIndex) {
            target.device.activePortIndex = target.portIndex
        }
        if (!target.device.default) {
            target.device.default = true
        }
        if (typeof target.device.switchStreams === "function") {
            target.device.switchStreams()
        }
        root.refreshTrigger++
    }

    function switchNextOutputDevice() {
        var list = outputDevices
        if (list.length <= 1)
            return
        var currentIndex = -1
        for (var i = 0; i < list.length; i++) {
            if (list[i].isActive) {
                currentIndex = i
                break
            }
        }
        var nextIndex = (currentIndex + 1) % list.length
        activateOutputDevice(nextIndex)
    }

    function switchNextInputDevice() {
        var list = inputDevices
        if (list.length <= 1)
            return
        var currentIndex = -1
        for (var i = 0; i < list.length; i++) {
            if (list[i].isActive) {
                currentIndex = i
                break
            }
        }
        var nextIndex = (currentIndex + 1) % list.length
        activateInputDevice(nextIndex)
    }

    function setPercent(value) {
        if (writable) sink.volume = Math.round(Math.max(0, Math.min(100, value)) / 100 * Audio.PulseAudio.NormalVolume)
    }
    function toggleMute() { if (available) sink.muted = !sink.muted }
    function setMicrophonePercent(value) {
        if (microphoneWritable && isFinite(value))
            microphone.volume = Math.round(Math.max(0, Math.min(100, value)) / 100 * Audio.PulseAudio.NormalVolume)
    }
    function toggleMicrophoneMute() {
        if (microphoneAvailable) microphone.muted = !microphone.muted
    }
}
