import QtQuick
import QtTest
import org.kde.plasma.private.volume as Audio
import "../../dynamic-island/contents/ui" as Island

TestCase {
    id: testCase
    name: "AudioSwitching"
    visible: true
    when: windowShown

    Island.AudioSource {
        id: audioSource
    }

    QtObject {
        id: mockStatus
        property var audio: audioSource
        property var battery: null
        property var brightness: null
    }

    QtObject {
        id: mockRoot
        property var desktopStatus: mockStatus
        property bool interactionHeld: false
    }

    Island.DesktopControls {
        id: controls
        islandRoot: mockRoot
        displayMode: "volume"
    }

    function test_audioSourceDevices() {
        wait(200);
        var outs = audioSource.outputDevices;
        verify(outs instanceof Array);
        console.warn("Detected output devices count:", outs.length);
        if (outs.length >= 2) {
            var origIdx = -1;
            for (var i = 0; i < outs.length; i++) {
                if (outs[i].isActive) { origIdx = i; break; }
            }
            verify(origIdx >= 0);

            // Cycle to next
            var nextIdx = (origIdx + 1) % outs.length;
            audioSource.activateOutputDevice(nextIdx);
            wait(200);

            var updated = audioSource.outputDevices;
            verify(updated[nextIdx].isActive, "Target device should be active");

            // Restore
            audioSource.activateOutputDevice(origIdx);
            wait(200);
            var restored = audioSource.outputDevices;
            verify(restored[origIdx].isActive, "Original device should be restored");
        }
    }

    function test_cycleFunctions() {
        wait(200);
        var outs = audioSource.outputDevices;
        if (outs.length >= 2) {
            var origIdx = -1;
            for (var i = 0; i < outs.length; i++) {
                if (outs[i].isActive) { origIdx = i; break; }
            }
            audioSource.switchNextOutputDevice();
            wait(200);
            var updated = audioSource.outputDevices;
            var expectedIdx = (origIdx + 1) % outs.length;
            verify(updated[expectedIdx].isActive);

            // Restore
            audioSource.activateOutputDevice(origIdx);
            wait(200);
        }
    }

    function test_desktopControlsSwitchButtons() {
        wait(200);
        var switchOut = findChild(controls, "switchOutputDevice");
        var outs = audioSource.outputDevices;
        if (outs.length > 1) {
            verify(switchOut !== null);
            verify(switchOut.visible);
        }

        var speakerLabel = findChild(controls, "speakerLabel");
        verify(speakerLabel !== null);
        verify(speakerLabel.text.length > 0);
    }

    function test_drawerExpandsAndHoldsInteraction() {
        wait(200);
        var switchOut = findChild(controls, "switchOutputDevice");
        if (switchOut && switchOut.visible) {
            compare(controls.outputExpanded, false);
            compare(mockRoot.interactionHeld, false);

            switchOut.clicked();
            compare(controls.outputExpanded, true);
            compare(mockRoot.interactionHeld, true, "interactionHeld must be true while drawer is open");

            switchOut.clicked();
            compare(controls.outputExpanded, false);
            compare(mockRoot.interactionHeld, false, "interactionHeld must be false after drawer is closed");
        }
    }
}
