pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import org.kde.kirigami 2.20 as Kirigami

Rectangle {
    id: root
    objectName: "desktopControls"
    property var islandRoot
    readonly property bool followPanel: !islandRoot || islandRoot.followPanelTheme !== false
    readonly property color primaryText: followPanel ? Kirigami.Theme.textColor : "white"
    readonly property color mutedText: followPanel ? Qt.rgba(Kirigami.Theme.textColor.r, Kirigami.Theme.textColor.g, Kirigami.Theme.textColor.b, 0.68) : "#aab3c4"
    property string displayMode: "all"
    readonly property bool showBattery: displayMode === "all" || displayMode === "battery" || displayMode === "power"
    readonly property bool showVolume: displayMode === "all" || displayMode === "volume"
    readonly property bool showBrightness: displayMode === "all" || displayMode === "brightness" || displayMode === "power"

    property bool outputExpanded: false
    property bool inputExpanded: false

    onOutputExpandedChanged: updateInteractionHeld()
    onInputExpandedChanged: updateInteractionHeld()

    function updateInteractionHeld() {
        if (islandRoot && typeof islandRoot.interactionHeld !== "undefined")
            islandRoot.interactionHeld = (outputExpanded || inputExpanded)
    }

    implicitHeight: body.implicitHeight + 24
    radius: 14
    color: root.followPanel
        ? Qt.rgba(Kirigami.Theme.textColor.r, Kirigami.Theme.textColor.g, Kirigami.Theme.textColor.b, 0.09)
        : Qt.rgba(1, 1, 1, 0.07)
    border.width: 0
    readonly property var status: islandRoot ? islandRoot.desktopStatus : null
    readonly property var audio: status ? status.audio : null
    readonly property var battery: status ? status.battery : null
    readonly property var brightness: status ? status.brightness : null

    ColumnLayout {
        id: body
        anchors {
            left: parent.left
            right: parent.right
            top: parent.top
            margins: 12
        }
        spacing: 6
        Label {
            text: root.displayMode === "battery" ? "BATTERY" : root.displayMode === "volume" ? "VOLUME" : root.displayMode === "brightness" ? "BRIGHTNESS" : (root.displayMode === "power" ? "POWER & DISPLAY" : "QUICK CONTROLS")
            color: root.mutedText
            font.pointSize: Kirigami.Theme.smallFont.pointSize
        }
        Label {
            visible: root.showBattery
            Layout.fillWidth: true
            text: root.battery && root.battery.available ? "Battery " + root.battery.percent + "% · " + (root.battery.charging ? "Charging" : root.battery.pluggedIn ? "Plugged in" : "On battery") : "Desktop power"
            color: root.primaryText
        }
        ProgressBar {
            Layout.fillWidth: true
            visible: root.showBattery && root.battery !== null && root.battery.available
            from: 0
            to: 100
            value: root.battery ? root.battery.percent : 0
            Accessible.name: "Battery charge"
        }

        // Performance / Power profile selector
        ColumnLayout {
            Layout.fillWidth: true
            visible: root.showBattery && !!(root.battery && root.battery.hasPowerProfiles && root.battery.profiles && root.battery.profiles.length > 0)
            spacing: 4

            Label {
                text: "Performance Profile"
                color: root.mutedText
                font.pointSize: Kirigami.Theme.smallFont.pointSize
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: 6

                Repeater {
                    model: (root.battery && root.battery.profiles) ? root.battery.profiles : []
                    delegate: Rectangle {
                        id: profileBtn
                        required property string modelData
                        required property int index
                        Layout.fillWidth: true
                        implicitHeight: 28
                        radius: 6

                        readonly property bool isSelected: (root.battery && root.battery.activeProfile === modelData)
                        readonly property string displayLabel: modelData === "power-saver" ? "Power Saver" : modelData === "balanced" ? "Balanced" : modelData === "performance" ? "Performance" : modelData

                        color: isSelected
                            ? (root.followPanel ? Kirigami.Theme.highlightColor : "#3DDC97")
                            : profHover.hovered ? (root.followPanel ? Qt.rgba(Kirigami.Theme.textColor.r, Kirigami.Theme.textColor.g, Kirigami.Theme.textColor.b, 0.12) : "#353b47")
                            : (root.followPanel ? Qt.rgba(Kirigami.Theme.textColor.r, Kirigami.Theme.textColor.g, Kirigami.Theme.textColor.b, 0.06) : "#2c313c")

                        border.width: 0

                        Behavior on color { ColorAnimation { duration: 120 } }

                        Label {
                            anchors.centerIn: parent
                            text: profileBtn.displayLabel
                            font.pointSize: Kirigami.Theme.defaultFont.pointSize
                            font.bold: profileBtn.isSelected
                            color: profileBtn.isSelected
                                ? (root.followPanel ? Kirigami.Theme.highlightedTextColor : "#15161b")
                                : (root.followPanel ? Kirigami.Theme.textColor : "#d0d7de")
                        }

                        HoverHandler { id: profHover }

                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                if (root.battery && root.battery.setProfile) {
                                    root.battery.setProfile(profileBtn.modelData)
                                }
                            }
                        }
                    }
                }
            }
        }
        RowLayout {
            visible: root.showVolume
            Layout.fillWidth: true
            spacing: 4

            Label {
                id: speakerLbl
                objectName: "speakerLabel"
                text: root.audio && root.audio.outputName ? root.audio.outputName : "Speaker"
                color: (root.audio && root.audio.outputDevices && root.audio.outputDevices.length > 1)
                    ? (root.followPanel ? Qt.rgba(Kirigami.Theme.textColor.r, Kirigami.Theme.textColor.g, Kirigami.Theme.textColor.b, 0.85) : "#c5cee0")
                    : root.mutedText
                font.pointSize: Kirigami.Theme.defaultFont.pointSize
                elide: Text.ElideRight
                Layout.fillWidth: true

                MouseArea {
                    anchors.fill: parent
                    enabled: !!(root.audio && root.audio.outputDevices && root.audio.outputDevices.length > 1)
                    cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                    onClicked: root.outputExpanded = !root.outputExpanded
                }
            }

            ToolButton {
                id: switchOutputBtn
                objectName: "switchOutputDevice"
                visible: !!(root.audio && root.audio.outputDevices && root.audio.outputDevices.length > 1)
                text: root.outputExpanded ? "▴" : "▾"
                font.pointSize: Kirigami.Theme.defaultFont.pointSize
                implicitHeight: 20
                implicitWidth: 24
                Accessible.name: "Switch output audio device"
                ToolTip.visible: hovered
                ToolTip.text: root.outputExpanded ? "Hide audio output devices" : "Switch audio output device"
                onClicked: root.outputExpanded = !root.outputExpanded
                background: Rectangle {
                    radius: 4
                    color: switchOutputBtn.hovered ? "#353b47" : "transparent"
                }
            }
        }

        // Inline device selection drawer for Output
        ColumnLayout {
            id: outputDrawer
            visible: root.showVolume && root.outputExpanded && !!(root.audio && root.audio.outputDevices && root.audio.outputDevices.length > 1)
            Layout.fillWidth: true
            spacing: 2

            Repeater {
                model: (root.audio && root.audio.outputDevices) ? root.audio.outputDevices : []
                delegate: Rectangle {
                    id: outDevRow
                    required property var modelData
                    required property int index
                    Layout.fillWidth: true
                    height: 26
                    radius: 4
                    color: modelData.isActive ? "#323946" : outRowHover.hovered ? "#2b303c" : "transparent"

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 8
                        anchors.rightMargin: 8
                        spacing: 6

                        Label {
                            text: outDevRow.modelData.isActive ? "✓" : "  "
                            color: "#88c0d0"
                            font.pointSize: Kirigami.Theme.defaultFont.pointSize
                            font.bold: true
                        }

                        Label {
                            text: outDevRow.modelData.name
                            Layout.fillWidth: true
                            color: outDevRow.modelData.isActive ? "white" : "#b0b8c6"
                            font.pointSize: Kirigami.Theme.defaultFont.pointSize
                            font.bold: outDevRow.modelData.isActive
                            elide: Text.ElideRight
                        }
                    }

                    HoverHandler { id: outRowHover }

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            if (root.audio && root.audio.activateOutputDevice)
                                root.audio.activateOutputDevice(outDevRow.index)
                            root.outputExpanded = false
                        }
                    }
                }
            }
        }

        RowLayout {
            visible: root.showVolume
            Layout.fillWidth: true
            Button {
                objectName: "toggleMute"
                text: root.audio && root.audio.muted ? "Unmute" : "Mute"
                enabled: root.audio !== null && root.audio.available
                Accessible.name: text + " audio"
                onClicked: root.audio.toggleMute()
            }
            Slider {
                objectName: "outputVolume"
                Layout.fillWidth: true
                from: 0
                to: 100
                stepSize: 1
                enabled: root.audio !== null && root.audio.writable
                value: root.audio ? root.audio.percent : 0
                Accessible.name: "Output volume"
                onMoved: root.audio.setPercent(value)
                onPressedChanged: if (root.islandRoot) root.islandRoot.interactionHeld = pressed
            }
            Label {
                text: root.audio && root.audio.available ? root.audio.percent + "%" : "No audio"
                color: root.primaryText
            }
        }

        RowLayout {
            visible: root.showVolume
            Layout.fillWidth: true
            spacing: 4

            Label {
                id: micLbl
                objectName: "microphoneLabel"
                text: root.audio && root.audio.inputName ? root.audio.inputName : "Microphone"
                color: (root.audio && root.audio.inputDevices && root.audio.inputDevices.length > 1)
                    ? (root.followPanel ? Qt.rgba(Kirigami.Theme.textColor.r, Kirigami.Theme.textColor.g, Kirigami.Theme.textColor.b, 0.85) : "#c5cee0")
                    : root.mutedText
                font.pointSize: Kirigami.Theme.defaultFont.pointSize
                elide: Text.ElideRight
                Layout.fillWidth: true

                MouseArea {
                    anchors.fill: parent
                    enabled: !!(root.audio && root.audio.inputDevices && root.audio.inputDevices.length > 1)
                    cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                    onClicked: root.inputExpanded = !root.inputExpanded
                }
            }

            ToolButton {
                id: switchInputBtn
                objectName: "switchInputDevice"
                visible: !!(root.audio && root.audio.inputDevices && root.audio.inputDevices.length > 1)
                text: root.inputExpanded ? "▴" : "▾"
                font.pointSize: Kirigami.Theme.defaultFont.pointSize
                implicitHeight: 20
                implicitWidth: 24
                Accessible.name: "Switch input microphone device"
                ToolTip.visible: hovered
                ToolTip.text: root.inputExpanded ? "Hide microphone devices" : "Switch microphone input device"
                onClicked: root.inputExpanded = !root.inputExpanded
                background: Rectangle {
                    radius: 4
                    color: switchInputBtn.hovered ? "#353b47" : "transparent"
                }
            }
        }

        // Inline device selection drawer for Input
        ColumnLayout {
            id: inputDrawer
            visible: root.showVolume && root.inputExpanded && !!(root.audio && root.audio.inputDevices && root.audio.inputDevices.length > 1)
            Layout.fillWidth: true
            spacing: 2

            Repeater {
                model: (root.audio && root.audio.inputDevices) ? root.audio.inputDevices : []
                delegate: Rectangle {
                    id: inDevRow
                    required property var modelData
                    required property int index
                    Layout.fillWidth: true
                    height: 26
                    radius: 4
                    color: modelData.isActive ? "#323946" : inRowHover.hovered ? "#2b303c" : "transparent"

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 8
                        anchors.rightMargin: 8
                        spacing: 6

                        Label {
                            text: inDevRow.modelData.isActive ? "✓" : "  "
                            color: "#88c0d0"
                            font.pointSize: Kirigami.Theme.defaultFont.pointSize
                            font.bold: true
                        }

                        Label {
                            text: inDevRow.modelData.name
                            Layout.fillWidth: true
                            color: inDevRow.modelData.isActive ? "white" : "#b0b8c6"
                            font.pointSize: Kirigami.Theme.defaultFont.pointSize
                            font.bold: inDevRow.modelData.isActive
                            elide: Text.ElideRight
                        }
                    }

                    HoverHandler { id: inRowHover }

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            if (root.audio && root.audio.activateInputDevice)
                                root.audio.activateInputDevice(inDevRow.index)
                            root.inputExpanded = false
                        }
                    }
                }
            }
        }

        RowLayout {
            visible: root.showVolume
            Layout.fillWidth: true
            Button {
                objectName: "toggleMicrophoneMute"
                text: root.audio && root.audio.microphoneMuted ? "Unmute" : "Mute"
                enabled: !!root.audio && root.audio.microphoneAvailable
                Accessible.name: text + " microphone"
                onClicked: root.audio.toggleMicrophoneMute()
            }
            Slider {
                objectName: "microphoneVolume"
                Layout.fillWidth: true
                from: 0
                to: 100
                stepSize: 1
                enabled: !!root.audio && root.audio.microphoneAvailable && root.audio.microphoneWritable
                value: root.audio ? root.audio.microphonePercent : 0
                Accessible.name: "Microphone input volume"
                onMoved: root.audio.setMicrophonePercent(value)
                onPressedChanged: if (root.islandRoot) root.islandRoot.interactionHeld = pressed
            }
            Label {
                text: root.audio && root.audio.microphoneAvailable ? root.audio.microphonePercent + "%" : "No microphone"
                color: root.primaryText
            }
        }
        Repeater {
            model: root.showBrightness && root.brightness ? root.brightness.displays : null
            delegate: ColumnLayout {
                id: displayRow
                required property string displayName
                required property string label
                required property int brightness
                required property int maxBrightness
                Layout.fillWidth: true
                spacing: 0
                Label {
                    text: displayRow.label || "Display brightness"
                    color: root.mutedText
                    font.pointSize: Kirigami.Theme.defaultFont.pointSize
                }
                RowLayout {
                    Layout.fillWidth: true
                    Slider {
                        Layout.fillWidth: true
                        from: Math.max(1, Math.ceil(displayRow.maxBrightness * 0.01))
                        to: Math.max(from, displayRow.maxBrightness)
                        value: displayRow.brightness
                        enabled: displayRow.maxBrightness > 0
                        Accessible.name: "Brightness for " + displayRow.label
                        onMoved: root.brightness.setBrightness(displayRow.displayName, value)
                        onPressedChanged: if (root.islandRoot) root.islandRoot.interactionHeld = pressed
                    }
                    Label {
                        text: displayRow.maxBrightness > 0 ? Math.round(displayRow.brightness / displayRow.maxBrightness * 100) + "%" : "Unavailable"
                        color: root.primaryText
                    }
                }
            }
        }
        Label {
            visible: root.showBrightness && (!root.brightness || !root.brightness.available)
            text: "No controllable display brightness"
            color: root.mutedText
            font.pointSize: Kirigami.Theme.defaultFont.pointSize
        }
    }
}
