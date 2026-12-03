import QtQuick 2.15
import QtQuick.Controls 2.15 as Controls
import org.kde.kirigami as Kirigami
import org.kde.plasma.private.mpris as Mpris

Item {
    id: root
    property var islandRoot
    readonly property var player: islandRoot ? islandRoot.currentMediaPlayer : null
    readonly property var cachedMedia: islandRoot && islandRoot.mediaData ? islandRoot.mediaData : ({})
    readonly property bool playing: player !== null && player.playbackStatus === Mpris.PlaybackStatus.Playing
    readonly property bool controllable: player !== null && player.canControl
    readonly property real duration: player ? Math.max(0, Number(player.length) || 0) : 0
    readonly property real position: player ? Math.max(0, Number(player.position) || 0) : 0
    readonly property string uiFont: islandRoot ? islandRoot.uiFont : "sans-serif"
    readonly property string trackTitle: player ? (player.track || "Untitled track") : (cachedMedia.playing ? cachedMedia.title || "Media playing" : "Nothing playing")

    implicitHeight: body.implicitHeight + 28
    height: implicitHeight

    function timeLabel(microseconds) {
        var seconds = Math.floor(Math.max(0, microseconds) / 1000000)
        return Math.floor(seconds / 60) + ":" + (seconds % 60 < 10 ? "0" : "") + seconds % 60
    }

    function seekTo(value) {
        if (root.controllable && root.player.canSeek && root.duration > 0)
            root.player.position = Math.round(Math.min(root.duration, Math.max(0, value)))
    }

    readonly property bool followPanel: !islandRoot || islandRoot.followPanelTheme !== false
    readonly property color primaryText: followPanel ? Kirigami.Theme.textColor : "#ffffff"
    readonly property color mutedText: followPanel ? Qt.rgba(Kirigami.Theme.textColor.r, Kirigami.Theme.textColor.g, Kirigami.Theme.textColor.b, 0.72) : "#b6b6c5"

    Rectangle {
        anchors.fill: parent
        color: root.followPanel
            ? Qt.rgba(Kirigami.Theme.textColor.r, Kirigami.Theme.textColor.g, Kirigami.Theme.textColor.b, 0.09)
            : "#202027"
        radius: 18
        border.width: 0
    }

    Column {
        id: body
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.margins: 14
        spacing: 10

        Row {
            width: parent.width
            spacing: 12

            Rectangle {
                width: 62
                height: 62
                radius: 10
                color: "#30303b"
                clip: true
                Kirigami.Icon {
                    anchors.centerIn: parent
                    width: 30
                    height: 30
                    source: "audio-x-generic"
                    color: "#b6b6cb"
                    visible: artwork.status !== Image.Ready
                }
                Image {
                    id: artwork
                    anchors.fill: parent
                    source: root.player ? root.player.artUrl : ""
                    asynchronous: true
                    fillMode: Image.PreserveAspectCrop
                    visible: status === Image.Ready
                    sourceSize.width: 124
                    sourceSize.height: 124
                }
                Controls.BusyIndicator {
                    anchors.centerIn: parent
                    width: 32
                    height: 32
                    running: artwork.status === Image.Loading
                    visible: running
                }
            }

            Column {
                width: parent.width - 74
                spacing: 3
                Row {
                    width: parent.width
                    spacing: 8

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: root.player ? (root.playing ? "NOW PLAYING" : (root.player.playbackStatus === Mpris.PlaybackStatus.Paused ? "PAUSED" : "STOPPED")) : "MEDIA"
                        color: root.mutedText
                        font.family: root.uiFont
                        font.pointSize: Kirigami.Theme.smallFont.pointSize
                        font.letterSpacing: 1
                    }

                    MediaVisualizer {
                        id: cardVisualizer
                        anchors.verticalCenter: parent.verticalCenter
                        height: 14
                        active: root.playing
                        targetSink: (root.islandRoot && root.islandRoot.desktopStatus && root.islandRoot.desktopStatus.audio) ? root.islandRoot.desktopStatus.audio.sink : null
                    }

                    Item {
                        // Spacer to push pinMedia to the right
                        width: Math.max(0, parent.width - (parent.children[0].width + cardVisualizer.width + pinMedia.width + 16))
                        height: 1
                    }

                    Controls.ToolButton {
                        id: pinMedia
                        objectName: "mediaPin"
                        width: 30
                        height: 20
                        checkable: true
                        checked: enabled && root.islandRoot.userSticky === "media"
                        enabled: root.islandRoot && root.islandRoot.mediaModeActive
                        icon.name: "pin"
                        icon.width: 14
                        icon.height: 14
                        icon.color: checked ? "#73dfad" : (enabled ? "#b6b6c5" : "#777783")
                        Accessible.name: "Pin media in panel"
                        Accessible.description: "Pin is cleared when playback pauses or stops"
                        onClicked: root.islandRoot.setPriority(checked ? "media" : "")
                        background: Rectangle {
                            radius: 4
                            color: pinMedia.checked ? "#284339" : (pinMedia.hovered ? "#34343e" : "transparent")
                            border.width: 0
                        }
                        Controls.ToolTip.visible: hovered
                        Controls.ToolTip.text: enabled ? (checked ? "Unpin media from panel" : "Pin media while playing") : "Play media to pin it in the panel"
                    }
                }
                Controls.ToolButton {
                    id: openPlayer
                    width: parent.width
                    height: 23
                    padding: 0
                    enabled: root.player !== null || !!root.cachedMedia.playing
                    Accessible.name: "Open media player: " + root.trackTitle
                    onClicked: if (root.islandRoot) root.islandRoot.activateMediaPlayer()
                    contentItem: Text {
                        textFormat: Text.PlainText
                        text: root.trackTitle
                        color: root.primaryText
                        font.family: root.uiFont
                        font.pointSize: Kirigami.Theme.defaultFont.pointSize + 1
                        font.weight: Font.DemiBold
                        elide: Text.ElideRight
                        verticalAlignment: Text.AlignVCenter
                    }
                    background: Rectangle {
                        radius: 4
                        color: root.followPanel
                            ? Qt.rgba(Kirigami.Theme.textColor.r, Kirigami.Theme.textColor.g, Kirigami.Theme.textColor.b, openPlayer.hovered ? 0.14 : 0)
                            : (openPlayer.hovered ? "#34343e" : "transparent")
                        border.width: 0
                    }
                    Controls.ToolTip {
                        id: metadataTip
                        visible: openPlayer.hovered
                        text: root.trackTitle
                        contentItem: Text {
                            text: metadataTip.text
                            textFormat: Text.PlainText
                            color: metadataTip.palette.toolTipText
                        }
                    }
                }
                Text {
                    width: parent.width
                    text: root.player ? [root.player.artist, root.player.identity].filter(function (part) { return !!part }).join(" · ") : (root.cachedMedia.playing ? (root.cachedMedia.artist || root.cachedMedia.source || "") : "Play something in your favourite app")
                    textFormat: Text.PlainText
                    color: root.mutedText
                    font.family: root.uiFont
                    font.pointSize: Kirigami.Theme.defaultFont.pointSize
                    elide: Text.ElideRight
                }
            }
        }

        Column {
            width: parent.width
            spacing: 0
            visible: root.duration > 0
            Controls.Slider {
                id: progress
                objectName: "mediaProgress"
                width: parent.width
                height: 24
                from: 0
                to: Math.max(1, root.duration)
                enabled: root.controllable && root.player.canSeek && root.duration > 0
                stepSize: 1000000
                live: false
                Accessible.name: "Playback position"
                Accessible.description: root.timeLabel(value) + " of " + root.timeLabel(root.duration)
                onMoved: root.seekTo(value)
                onPressedChanged: {
                    if (root.islandRoot && typeof root.islandRoot.interactionHeld !== "undefined")
                        root.islandRoot.interactionHeld = pressed
                }
                Binding {
                    target: progress
                    property: "value"
                    value: Math.min(root.duration, root.position)
                    when: !progress.pressed
                    restoreMode: Binding.RestoreNone
                }
                background: Rectangle {
                    x: progress.leftPadding
                    y: (progress.height - height) / 2
                    width: progress.availableWidth
                    height: 4
                    radius: 2
                    color: "#464653"
                    Rectangle {
                        width: parent.width * progress.visualPosition
                        height: parent.height
                        radius: 2
                        color: "#b8a6ef"
                    }
                }
                handle: Rectangle {
                    x: progress.leftPadding + progress.visualPosition * (progress.availableWidth - width)
                    y: (progress.height - height) / 2
                    width: 10
                    height: 10
                    radius: 5
                    color: progress.activeFocus ? "#ffffff" : "#cdbef5"
                    visible: progress.enabled
                }
            }
            Row {
                width: parent.width
                Text {
                    width: parent.width / 2
                    text: root.timeLabel(progress.pressed ? progress.value : root.position)
                    color: root.mutedText
                    font.family: root.uiFont
                    font.pointSize: Kirigami.Theme.smallFont.pointSize
                }
                Text {
                    width: parent.width / 2
                    text: root.timeLabel(root.duration)
                    horizontalAlignment: Text.AlignRight
                    color: root.mutedText
                    font.family: root.uiFont
                    font.pointSize: Kirigami.Theme.smallFont.pointSize
                }
            }
        }

        Row {
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: 12
            MediaButton {
                objectName: "mediaPrevious"
                icon.source: Qt.resolvedUrl("../images/media-previous.svg")
                text: "Previous track"
                enabled: root.controllable && root.player.canGoPrevious
                onClicked: root.player.Previous()
            }
            MediaButton {
                objectName: "mediaPlayPause"
                icon.source: Qt.resolvedUrl(root.playing ? "../images/media-pause.svg" : "../images/media-play.svg")
                text: root.playing ? "Pause" : "Play"
                enabled: root.controllable && (root.playing ? root.player.canPause : root.player.canPlay)
                onClicked: {
                    if (root.playing) root.player.Pause()
                    else root.player.Play()
                }
            }
            MediaButton {
                objectName: "mediaNext"
                icon.source: Qt.resolvedUrl("../images/media-next.svg")
                text: "Next track"
                enabled: root.controllable && root.player.canGoNext
                onClicked: root.player.Next()
            }
        }
    }

    component MediaButton: Controls.ToolButton {
        id: control
        width: 42
        height: 36
        display: Controls.AbstractButton.IconOnly
        icon.width: 22
        icon.height: 22
        Accessible.name: text
        // Render packaged glyphs directly; icon lookup in the current Qt style
        // or desktop theme must not decide whether playback controls are visible.
        contentItem: Item {
            Image {
                objectName: "mediaGlyph"
                anchors.centerIn: parent
                width: control.icon.width
                height: control.icon.height
                sourceSize.width: width
                sourceSize.height: height
                source: control.icon.source
                opacity: control.enabled ? 1 : 0.45
                fillMode: Image.PreserveAspectFit
            }
        }
        background: Rectangle {
            radius: 10
            color: control.down ? "#575069" : (control.hovered ? "#454050" : "#303039")
            border.width: 0
        }
        Controls.ToolTip.visible: hovered
        Controls.ToolTip.text: text
    }

    Timer {
        interval: 1000
        repeat: true
        running: root.visible && root.playing
        triggeredOnStart: true
        onTriggered: if (root.player) root.player.updatePosition()
    }

    HoverHandler {
        onHoveredChanged: {
            if (!root.islandRoot) return
            if (hovered) root.islandRoot.cancelCollapse()
            else root.islandRoot.scheduleCollapse()
        }
    }
}
