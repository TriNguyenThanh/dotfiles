import QtQuick
import QtTest
import "../../dynamic-island/contents/ui" as Island

TestCase {
    id: testCase
    name: "DataPoller"
    visible: true
    when: windowShown

    QtObject {
        id: mockRoot
        property var sysData: null
        property var mediaData: null
        property var installData: null
        property var llmData: null
        property string activePlayer: ""
        property string playerIdentity: ""
        property int playerPid: 0
        property string mediaText: ""
        property string userSticky: ""
        property bool mediaModeActive: false
        property bool installModeActive: false
        property bool llmModeActive: false
        property string pillLlmModel: ""
        property string pillLlmPhase: "idle"
        property real pillLlmTps: 0
    }

    Island.DataPoller {
        id: poller
        islandRoot: mockRoot
        homeDirectory: "/home/trislord"
    }

    function init() {
        mockRoot.sysData = null;
        mockRoot.mediaData = null;
        mockRoot.installData = null;
        mockRoot.llmData = null;
    }

    function test_sysDataIngestion() {
        poller.readJsonCaches();
        tryVerify(function () {
            return mockRoot.sysData !== null && typeof mockRoot.sysData.cpu === "number";
        }, 1500, "sysData was not populated from dynamic-island-sys.json");

        verify(mockRoot.sysData.cpu >= 0);
        verify(typeof mockRoot.sysData.ram === "number");
    }

    function test_llmHandling() {
        poller.handleJsonData(poller.llmCmd, {
            model: "llama3",
            phase: "generating",
            tokens_per_second: 24.5
        });
        compare(mockRoot.pillLlmModel, "llama3");
        compare(mockRoot.pillLlmPhase, "processing");
        compare(mockRoot.pillLlmTps, 24.5);

        poller.handleJsonData(poller.llmCmd, {
            model: "llama3",
            phase: "idle",
            tokens_per_second: 0
        });
        compare(mockRoot.pillLlmPhase, "idle");
        compare(mockRoot.pillLlmTps, 0);
    }

    function test_installHandling() {
        mockRoot.userSticky = "install";
        mockRoot.installModeActive = false;
        poller.handleJsonData(poller.installCmd, {
            action: "none",
            package: ""
        });
        compare(mockRoot.userSticky, "");
        verify(mockRoot.installData !== null);
    }
}
