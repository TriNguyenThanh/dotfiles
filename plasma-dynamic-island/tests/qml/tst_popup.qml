import QtQuick
import QtTest
import org.kde.plasma.private.mpris as Mpris
import "../../dynamic-island/contents/ui" as Island

TestCase {
    id: testCase
    name: "PopupIntegration"
    when: windowShown
    visible: true
    width: 440
    height: 700

    QtObject {
        id: fakeAudio
        property bool available: true
        property bool writable: true
        property int percent: 40
        property bool muted: false
        property bool microphoneAvailable: true
        property bool microphoneWritable: true
        property int microphonePercent: 55
        property bool microphoneMuted: false
        property string outputName: "Speaker"
        property string inputName: "Microphone"
        function setPercent(value) { percent = Math.round(value) }
        function toggleMute() { muted = !muted }
        function setMicrophonePercent(value) { microphonePercent = Math.round(value) }
        function toggleMicrophoneMute() { microphoneMuted = !microphoneMuted }
    }
    QtObject { id: fakeStatus; property var audio: fakeAudio; property var battery: null; property var brightness: null }
    QtObject {
        id: fakePlayer
        property real position: 30000000
        readonly property var api: {
            var player = {
                playbackStatus: Mpris.PlaybackStatus.Paused,
                canControl: true, canSeek: true, canGoPrevious: true, canGoNext: true,
                canPlay: true, canPause: true, track: "Test song", artist: "Test artist",
                identity: "Test player", artUrl: "", length: 180000000,
                updatePosition: function() {}
            }
            Object.defineProperty(player, "position", {
                get: function() { return fakePlayer.position },
                set: function(value) { fakePlayer.position = value }
            })
            return player
        }
    }
    QtObject {
        id: host
        property string uiFont: "sans-serif"
        property alias activePage: navigation.currentPage
        property var pageNavigation: navigation
        property bool popupPinned: false
        property bool expanded: true
        property bool interactionHeld: false
        property var currentMediaPlayer: null
        property var mediaData: ({})
        property var sysData: ({cpu: 12, ram: 35})
        property var llmData: ({})
        property var installData: ({})
        property var desktopStatus: fakeStatus
        property var calendarPlugins: []
        property var shelfUrls: []
        property string priorityMode: "idle"
        property string userSticky: ""
        property bool mediaModeActive: false
        property bool llmModeActive: false
        property bool installModeActive: false
        property color accentGreen: "#3DDC97"
        function cancelCollapse() {}
        function scheduleCollapse() {}
        function activateSystemMonitor() {}
        function activateMediaPlayer() {}
        function activateLlmRunner() {}
        function activateInstallTerminal() {}
        function activateCalendar() {}
        function setPriority(mode) { userSticky = mode }
        function addShelfUrls(urls) { shelfUrls = urls }
        function removeShelfUrl(url) { shelfUrls = shelfUrls.filter(function (item) { return item !== url }) }
        function clearShelf() { shelfUrls = [] }
    }
    Island.NavigationController {
        id: navigation
        blocked: host.interactionHeld
    }
    Island.ExpandedView { id: popup; width: 420; height: implicitHeight; islandRoot: host }

    function init() {
        host.interactionHeld = false
        host.activePage = "system"
        host.shelfUrls = []
        host.currentMediaPlayer = null
        fakeAudio.available = true
        fakeAudio.writable = true
        fakeAudio.percent = 40
        fakeAudio.muted = false
        fakeAudio.microphoneAvailable = true
        fakeAudio.microphoneWritable = true
        fakeAudio.microphonePercent = 55
        fakeAudio.microphoneMuted = false
        fakeStatus.audio = fakeAudio
        wait(270)
    }
    function page() {
        var loader = findChild(popup, "functionPage")
        verify(loader !== null)
        tryCompare(loader, "status", Loader.Ready)
        verify(loader.item !== null)
        return loader.item
    }
    function selectPage(key) {
        host.activePage = key
        wait(30)
        return page()
    }
    function test_singleFunctionAndBoundedHeight() {
        var keys = ["system", "media", "volume", "power", "calendar", "files", "llm", "install"]
        host.shelfUrls = ["file:///tmp/example.txt"]
        for (var i = 0; i < keys.length; ++i) {
            var current = selectPage(keys[i])
            verify(popup.implicitHeight > 0 && popup.implicitHeight <= 680, keys[i] + " height")
            var desktop = findChild(popup, "desktopControls")
            if (["volume", "power"].indexOf(keys[i]) >= 0) {
                verify(desktop !== null)
                compare(desktop.displayMode, keys[i])
                compare(findChild(desktop, "outputVolume").visible, keys[i] === "volume")
                compare(findChild(desktop, "microphoneVolume").visible, keys[i] === "volume")
                compare(findChild(desktop, "toggleMicrophoneMute").visible, keys[i] === "volume")
            } else {
                compare(desktop, null)
            }
            compare(findChild(popup, "mediaPlayPause") !== null, keys[i] === "media")
            compare(findChild(popup, "shelfRemove") !== null, keys[i] === "files")
            if (keys[i] === "calendar") {
                tryCompare(current, "status", Loader.Ready)
                verify(current.item !== null)
                verify(typeof current.item.refreshAgenda === "function")
                wait(500)
            } else {
                verify(typeof current.refreshAgenda !== "function")
                verify(current.source === undefined)
            }
            if (["system", "llm", "install"].indexOf(keys[i]) >= 0)
                compare(current.modeId, keys[i])
        }
    }
    function test_navigationButtonsAndWheel() {
        var next = findChild(popup, "nextFunction")
        var previous = findChild(popup, "previousFunction")
        var header = findChild(popup, "functionNavigation")
        verify(next !== null && previous !== null && header !== null)
        verify(next.Accessible.name.length > 0 && previous.Accessible.name.length > 0)
        mouseClick(next)
        compare(host.activePage, "media")
        mouseClick(previous)
        compare(host.activePage, "system")
        mouseClick(previous)
        compare(host.activePage, "dashboard")
        mouseClick(previous)
        compare(host.activePage, "install")
        next.forceActiveFocus()
        keyClick(Qt.Key_Space)
        compare(host.activePage, "dashboard")
        keyClick(Qt.Key_Space)
        compare(host.activePage, "system")
        mouseWheel(header, header.width / 2, header.height / 2, 0, -120)
        compare(host.activePage, "media")
        mouseWheel(header, header.width / 2, header.height / 2, 0, 120)
        compare(host.activePage, "system")
    }
    function test_fileShelfActionsAndInteractionHold() {
        var shelf = selectPage("files")
        compare(shelf.urls.length, 0)
        verify(!findChild(shelf, "shelfClear").enabled)
        host.shelfUrls = ["file:///tmp/example.txt", "file:///tmp/another.txt"]
        tryVerify(function() { return findChild(shelf, "shelfRemove") !== null })
        wait(30)
        mouseClick(findChild(shelf, "shelfRemove"))
        compare(host.shelfUrls.length, 1)
        shelf.holdInteraction(true)
        verify(host.interactionHeld)
        navigation.step(1)
        navigation.scroll(-120, 0, false)
        compare(host.activePage, "files")
        shelf.holdInteraction(false)
        mouseClick(findChild(shelf, "shelfClear"))
        compare(host.shelfUrls.length, 0)
        mouseClick(findChild(popup, "nextFunction"))
        compare(host.activePage, "llm")
        compare(findChild(popup, "shelfRemove"), null)
    }
    function test_audioControls() {
        selectPage("volume")
        var card = findChild(popup, "desktopControls")
        verify(card !== null)
        var speakerLabel = findChild(card, "speakerLabel")
        verify(speakerLabel !== null)
        compare(speakerLabel.text, "Speaker")
        fakeAudio.outputName = "USB Audio DAC"
        compare(speakerLabel.text, "USB Audio DAC")
        fakeAudio.outputName = "Speaker"
        var volume = findChild(card, "outputVolume")
        verify(volume.enabled)
        volume.forceActiveFocus()
        keyClick(Qt.Key_Right)
        compare(fakeAudio.percent, 41)
        fakeAudio.percent = 65
        compare(Math.round(volume.value), 65)
        mouseClick(findChild(card, "toggleMute"))
        verify(fakeAudio.muted)
        fakeAudio.available = false
        verify(!volume.enabled || !findChild(card, "toggleMute").enabled)
        fakeAudio.available = true
    }
    function test_volumeDragBlocksNavigation() {
        var volume = findChild(selectPage("volume"), "outputVolume")
        mousePress(volume, 30, volume.height / 2)
        verify(volume.pressed)
        verify(host.interactionHeld)
        navigation.step(1)
        navigation.scroll(-120, 0, false)
        compare(host.activePage, "volume")
        mouseRelease(volume, 30, volume.height / 2)
        verify(!host.interactionHeld)
        navigation.step(1)
        compare(host.activePage, "power")
    }
    function test_microphoneControlsIndependentFromOutput() {
        var card = selectPage("volume")
        var microphone = findChild(card, "microphoneVolume")
        var mute = findChild(card, "toggleMicrophoneMute")
        verify(microphone !== null && mute !== null)
        verify(microphone.enabled && mute.enabled)
        compare(microphone.from, 0)
        compare(microphone.to, 100)
        verify(microphone.Accessible.name.length > 0 && mute.Accessible.name.length > 0)
        microphone.forceActiveFocus()
        keyClick(Qt.Key_Right)
        compare(fakeAudio.microphonePercent, 56)
        compare(fakeAudio.percent, 40)
        fakeAudio.microphonePercent = 73
        compare(Math.round(microphone.value), 73)
        keyClick(Qt.Key_Left)
        compare(fakeAudio.microphonePercent, 72)
        compare(fakeAudio.percent, 40)
        mouseClick(mute)
        verify(fakeAudio.microphoneMuted)
        verify(!fakeAudio.muted)
        mouseClick(findChild(card, "toggleMute"))
        verify(fakeAudio.muted)
        verify(fakeAudio.microphoneMuted)
        mouseClick(mute)
        verify(!fakeAudio.microphoneMuted)
        verify(fakeAudio.muted)
        fakeAudio.percent = 24
        compare(fakeAudio.microphonePercent, 72)
        compare(Math.round(microphone.value), 72)
    }
    function test_microphoneAvailabilityAndReadonly() {
        var card = selectPage("volume")
        var microphone = findChild(card, "microphoneVolume")
        var mute = findChild(card, "toggleMicrophoneMute")
        fakeAudio.available = false
        fakeAudio.writable = false
        verify(microphone.enabled && mute.enabled)
        microphone.forceActiveFocus()
        keyClick(Qt.Key_Right)
        compare(fakeAudio.microphonePercent, 56)
        fakeAudio.microphoneAvailable = false
        verify(!microphone.enabled && !mute.enabled)
        mouseClick(mute)
        mouseClick(microphone, microphone.width - 10, microphone.height / 2)
        compare(fakeAudio.microphonePercent, 56)
        verify(!fakeAudio.microphoneMuted)
        verify(!host.interactionHeld)
        fakeAudio.microphoneAvailable = true
        fakeAudio.microphoneWritable = false
        verify(!microphone.enabled && mute.enabled)
        mouseClick(microphone, microphone.width - 10, microphone.height / 2)
        compare(fakeAudio.microphonePercent, 56)
        mouseClick(mute)
        verify(fakeAudio.microphoneMuted)
        mouseClick(mute)
        verify(!fakeAudio.microphoneMuted)
        fakeAudio.microphoneWritable = true
        verify(microphone.enabled && mute.enabled)
        fakeStatus.audio = null
        verify(!microphone.enabled && !mute.enabled)
        verify(!findChild(card, "outputVolume").enabled)
        verify(!findChild(card, "toggleMute").enabled)
    }
    function test_microphoneDragBlocksNavigation() {
        var microphone = findChild(selectPage("volume"), "microphoneVolume")
        mousePress(microphone, 30, microphone.height / 2)
        verify(microphone.pressed)
        verify(host.interactionHeld)
        navigation.step(1)
        navigation.scroll(-120, 0, false)
        compare(host.activePage, "volume")
        mouseMove(microphone, microphone.width + 50, microphone.height / 2)
        verify(host.interactionHeld)
        mouseRelease(microphone, microphone.width + 50, microphone.height / 2)
        verify(!host.interactionHeld)
        compare(fakeAudio.percent, 40)
        navigation.step(1)
        compare(host.activePage, "power")
    }
    function test_seekDragBlocksNavigation() {
        host.currentMediaPlayer = fakePlayer.api
        var progress = findChild(selectPage("media"), "mediaProgress")
        verify(progress.enabled)
        mousePress(progress, 30, progress.height / 2)
        verify(progress.pressed)
        verify(host.interactionHeld)
        navigation.step(1)
        navigation.scroll(-120, 0, false)
        compare(host.activePage, "media")
        mouseRelease(progress, 30, progress.height / 2)
        verify(!host.interactionHeld)
        navigation.step(1)
        compare(host.activePage, "volume")
    }
    function test_contentWheelDoesNotSwitchFunction() {
        host.shelfUrls = Array.from({length: 20}, function(_, i) { return "file:///tmp/" + i })
        var shelf = selectPage("files")
        mouseWheel(shelf, shelf.width / 2, shelf.height / 2, 0, -120)
        compare(host.activePage, "files")
        var calendarLoader = selectPage("calendar")
        tryCompare(calendarLoader, "status", Loader.Ready)
        wait(500)
        mouseWheel(calendarLoader.item, calendarLoader.width / 2, calendarLoader.height / 2, 0, -120)
        compare(host.activePage, "calendar")
    }
}
