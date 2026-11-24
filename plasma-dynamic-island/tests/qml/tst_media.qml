import QtQuick
import QtTest
import org.kde.plasma.private.mpris as Mpris
import "../../dynamic-island/contents/ui" as Island

TestCase {
    id: testCase
    name: "MediaCard"
    visible: true
    width: 410
    height: 300
    when: windowShown
    QtObject {
        id: player
        property int playbackStatus: Mpris.PlaybackStatus.Paused
        property bool canControl: true
        property bool canGoPrevious: true
        property bool canGoNext: true
        property bool canPlay: true
        property bool canPause: true
        property bool canSeek: true
        property string track: "Test song"
        property string artist: "Test artist"
        property string identity: "Test player"
        property string artUrl: ""
        property real length: 180000000
        property real position: 30000000
        property int previousCalls: 0
        property int nextCalls: 0
        function play() { playbackStatus = Mpris.PlaybackStatus.Playing }
        function pause() { playbackStatus = Mpris.PlaybackStatus.Paused }
        function previous() { previousCalls++ }
        function next() { nextCalls++ }
        function updatePosition() {}
    }
    QtObject {
        id: host
        readonly property var playerApi: {
            var api = { Play: function() { player.play() }, Pause: function() { player.pause() }, Previous: function() { player.previous() }, Next: function() { player.next() }, updatePosition: function() {} }
            var keys = ["playbackStatus", "canControl", "canGoPrevious", "canGoNext", "canPlay", "canPause", "canSeek", "track", "artist", "identity", "artUrl", "length", "position"]
            keys.forEach(function(key) {
                Object.defineProperty(api, key, {get: function() { return player[key] }, set: function(value) { player[key] = value }})
            })
            return api
        }
        property var currentMediaPlayer: playerApi
        property var mediaData: ({})
        property string uiFont: "sans-serif"
        property string userSticky: ""
        property bool interactionHeld: false
        readonly property bool mediaModeActive: currentMediaPlayer !== null && currentMediaPlayer.playbackStatus === Mpris.PlaybackStatus.Playing
        function setPriority(mode) { userSticky = mode }
        function cancelCollapse() {}
        function scheduleCollapse() {}
        function activateMediaPlayer() {}
    }
    Island.MediaCard { id: card; width: 410; islandRoot: host }
    function init() {
        host.currentMediaPlayer = host.playerApi
        player.playbackStatus = Mpris.PlaybackStatus.Paused
        player.canControl = true
        player.canSeek = true
        player.canGoPrevious = true
        player.canGoNext = true
        player.canPlay = true
        player.canPause = true
        player.position = 30000000
        player.previousCalls = 0
        player.nextCalls = 0
        host.userSticky = ""
        host.interactionHeld = false
        wait(30)
    }
    function verifyPlaybackGlyph(buttonName, assetName, enabled) {
        var button = findChild(card, buttonName)
        verify(button !== null, buttonName + " exists")
        compare(button.enabled, enabled)
        var glyph = findChild(button, "mediaGlyph")
        verify(glyph !== null, buttonName + " has a playback glyph")
        tryCompare(glyph, "status", Image.Ready)
        verify(glyph.visible && glyph.width > 0 && glyph.height > 0,
               buttonName + " glyph is visible")
        verify(String(glyph.source).endsWith("/images/" + assetName),
               buttonName + " uses the expected playback symbol")

        // Inspect the composed card, so a loaded image hidden by its style,
        // opacity, clipping or placement still fails this regression check.
        card.forceActiveFocus()
        wait(30)
        var rendered = grabImage(card)
        var origin = button.mapToItem(card, 0, 0)
        var scaleX = rendered.width / card.width
        var scaleY = rendered.height / card.height
        var left = origin.x * scaleX
        var top = origin.y * scaleY
        var width = button.width * scaleX
        var height = button.height * scaleY
        var backgroundX = Math.floor(left + width * 0.12)
        var backgroundY = Math.floor(top + height / 2)
        var red = rendered.red(backgroundX, backgroundY)
        var green = rendered.green(backgroundX, backgroundY)
        var blue = rendered.blue(backgroundX, backgroundY)
        var lightPixels = 0
        for (var y = Math.floor(top + height * 0.2); y < top + height * 0.8; ++y) {
            for (var x = Math.floor(left + width * 0.25); x < left + width * 0.75; ++x) {
                if (rendered.red(x, y) > red + 25
                        && rendered.green(x, y) > green + 25
                        && rendered.blue(x, y) > blue + 25)
                    ++lightPixels
            }
        }
        verify(lightPixels >= 8, buttonName + " renders a contrasting glyph, enabled=" + enabled)
    }
    function test_playbackGlyphsRender() {
        verifyPlaybackGlyph("mediaPrevious", "media-previous.svg", true)
        verifyPlaybackGlyph("mediaPlayPause", "media-play.svg", true)
        verifyPlaybackGlyph("mediaNext", "media-next.svg", true)

        player.playbackStatus = Mpris.PlaybackStatus.Playing
        verifyPlaybackGlyph("mediaPlayPause", "media-pause.svg", true)

        player.canControl = false
        verifyPlaybackGlyph("mediaPrevious", "media-previous.svg", false)
        verifyPlaybackGlyph("mediaPlayPause", "media-pause.svg", false)
        verifyPlaybackGlyph("mediaNext", "media-next.svg", false)

        host.currentMediaPlayer = null
        verifyPlaybackGlyph("mediaPrevious", "media-previous.svg", false)
        verifyPlaybackGlyph("mediaPlayPause", "media-play.svg", false)
        verifyPlaybackGlyph("mediaNext", "media-next.svg", false)
    }
    function test_pausedControls() {
        var toggle = findChild(card, "mediaPlayPause")
        verify(toggle.enabled)
        compare(toggle.text, "Play")
        mouseClick(toggle)
        compare(player.playbackStatus, Mpris.PlaybackStatus.Playing)
        compare(toggle.text, "Pause")
        mouseClick(toggle)
        compare(player.playbackStatus, Mpris.PlaybackStatus.Paused)
        var next = findChild(card, "mediaNext")
        var previous = findChild(card, "mediaPrevious")
        mouseClick(next)
        mouseClick(previous)
        compare(player.nextCalls, 1)
        compare(player.previousCalls, 1)
    }
    function test_capabilitiesAndSeeking() {
        var next = findChild(card, "mediaNext")
        player.canGoNext = false
        verify(!next.enabled)
        card.seekTo(90000000)
        compare(player.position, 90000000)
        player.canSeek = false
        verify(!findChild(card, "mediaProgress").enabled)
        card.seekTo(10000000)
        compare(player.position, 90000000)
        player.canControl = false
        verify(!findChild(card, "mediaPlayPause").enabled)
    }
    function test_emptyAndStopped() {
        host.currentMediaPlayer = null
        compare(card.trackTitle, "Nothing playing")
        verify(!findChild(card, "mediaPlayPause").enabled)
        verify(!findChild(card, "mediaProgress").visible)
        verify(card.implicitHeight > 100)
        host.currentMediaPlayer = host.playerApi
        player.playbackStatus = Mpris.PlaybackStatus.Stopped
        verify(findChild(card, "mediaPlayPause").enabled)
        compare(card.timeLabel(65000000), "1:05")
    }
    function test_pin() {
        var pin = findChild(card, "mediaPin")
        verify(!pin.enabled)
        player.playbackStatus = Mpris.PlaybackStatus.Playing
        verify(pin.enabled)
        mouseClick(pin)
        compare(host.userSticky, "media")
        verify(pin.checked)
        mouseClick(pin)
        compare(host.userSticky, "")
        verify(!pin.checked)
        mouseClick(pin)
        player.playbackStatus = Mpris.PlaybackStatus.Paused
        verify(!pin.enabled)
        verify(!pin.checked)
    }
    function test_seekDragHoldsPopup() {
        var progress = findChild(card, "mediaProgress")
        mousePress(progress, 30, progress.height / 2)
        verify(progress.pressed)
        verify(host.interactionHeld)
        mouseMove(progress, progress.width + 50, progress.height / 2)
        verify(host.interactionHeld)
        mouseRelease(progress, progress.width + 50, progress.height / 2)
        verify(!progress.pressed)
        verify(!host.interactionHeld)
    }
    function test_seekKeyboard() {
        var progress = findChild(card, "mediaProgress")
        progress.forceActiveFocus()
        compare(progress.value, 30000000)
        verify(progress.activeFocus)
        keyClick(Qt.Key_Right)
        compare(player.position, 31000000)
    }
    function test_keyboard() {
        var toggle = findChild(card, "mediaPlayPause")
        toggle.forceActiveFocus()
        keyClick(Qt.Key_Space)
        compare(player.playbackStatus, Mpris.PlaybackStatus.Playing)
    }
}
