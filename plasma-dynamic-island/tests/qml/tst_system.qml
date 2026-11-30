import QtQuick
import QtTest
import "../../dynamic-island/contents/ui" as Island

TestCase {
    id: testCase
    name: "SystemCard"
    visible: true
    width: 460
    height: 620
    when: windowShown

    QtObject {
        id: mockRoot
        property string uiFont: "sans-serif"
        property string priorityMode: ""
        property bool showGpuStats: false
        property var sysData: ({})
        property int opens: 0
        function activateSystemMonitor() { opens++ }
        function setPriority(mode) { priorityMode = mode }
        function cancelCollapse() {}
        function scheduleCollapse() {}
    }
    Island.SystemCard {
        id: card
        width: 440
        islandRoot: mockRoot
    }

    function item(name) {
        var result = findChild(card, name);
        verify(result !== null, "Missing " + name);
        return result;
    }
    function text(name) { return item(name).text; }
    function completeData() {
        return {
            cpu: 0, ram: 24, cpu_model: "<b>Test CPU</b>", cpu_cores: 8,
            memory: {total_bytes: 17179869184, used_bytes: 8589934592, available_bytes: 8589934592,
                swap_total_bytes: 2147483648, swap_used_bytes: 0},
            network: {available: true, interfaces: ["<eth0>", "wlan0"], download_bps: 1024, upload_bps: 1048576},
            disks: [{mount: "/", total_bytes: 107374182400, used_bytes: 53687091200, available_bytes: 53687091200, used_percent: 50},
                {mount: "/home/<user>", total_bytes: 214748364800, used_bytes: 0, available_bytes: 214748364800, used_percent: 0}],
            disk_io: {available: true, devices: ["sda", "nvme0n1"], read_bps: 2048, write_bps: 2097152},
            gpus: [{name: "GPU <test>", util: 0}]
        };
    }
    function init() {
        mockRoot.priorityMode = "";
        mockRoot.showGpuStats = false;
        mockRoot.opens = 0;
        mockRoot.sysData = {};
    }

    function test_completeAndPlainText() {
        mockRoot.sysData = completeData();
        compare(card.modeId, "system");
        compare(text("systemCpuPercent"), "0%");
        compare(item("systemCpuProgress").value, 0);
        verify(item("systemCpuProgress").visible);
        compare(text("systemCpuDetail"), "<b>Test CPU</b> · 8 logical CPUs");
        compare(text("systemRamPercent"), "50%");
        compare(text("systemRamDetail"), "8.0 GiB / 16.0 GiB used");
        compare(text("systemRamExtra"), "Swap: 0 B / 2.0 GiB used");
        compare(text("systemInterfaces"), "<eth0>, wlan0");
        compare(text("systemNetworkRates"), "Rx: 1.0 KiB/s    Tx: 1.0 MiB/s");
        tryCompare(item("systemDiskMount0"), "text", "/");
        compare(text("systemDiskCapacity0"), "50.0 GiB / 100.0 GiB used · 50%");
        compare(text("systemDiskCapacity1"), "0 B / 200.0 GiB used · 0%");
        compare(text("systemDiskRates"), "Read: 2.0 KiB/s    Write: 2.0 MiB/s");
        compare(text("systemDiskDevices"), "sda, nvme0n1");
        compare(findChild(card, "systemGpu0"), null);
        mockRoot.showGpuStats = true;
        compare(text("systemGpu0"), "GPU · GPU <test> · 0%");
        ["systemCpuDetail", "systemInterfaces", "systemDiskMount1", "systemGpu0"].forEach(function(name) {
            compare(item(name).textFormat, Text.PlainText);
            compare(item(name).Accessible.name, item(name).text);
        });
        mockRoot.showGpuStats = false;
        compare(findChild(card, "systemGpu0"), null);
        wait(0); // Allow positioners to settle before checking the popup bound.
        verify(card.implicitHeight <= 600, "System card must fit popup");
        verify(item("systemOpenMonitor").width > 40);
        verify(item("systemOpenMonitor").x >= item("systemPin").x + item("systemPin").width);
    }

    function test_rateStatesAndReactiveReplacement() {
        var data = completeData();
        data.network.download_bps = 0;
        data.network.upload_bps = null;
        data.disk_io.read_bps = null;
        data.disk_io.write_bps = 0;
        mockRoot.sysData = data;
        compare(text("systemNetworkRates"), "Rx: 0 B/s    Tx: Collecting…");
        compare(text("systemDiskRates"), "Read: Collecting…    Write: 0 B/s");
        data = completeData();
        data.cpu = 87;
        data.network.download_bps = 512;
        mockRoot.sysData = data;
        compare(text("systemCpuPercent"), "87%");
        compare(item("systemCpuProgress").value, 87);
        compare(text("systemNetworkRates"), "Rx: 512 B/s    Tx: 1.0 MiB/s");
        mockRoot.sysData = {};
        compare(text("systemNetworkRates"), "Rx: Unavailable    Tx: Unavailable");
        verify(item("systemDisksEmpty").visible);
        compare(findChild(card, "systemDiskMount0"), null);
    }

    function test_legacy() {
        mockRoot.sysData = {cpu: 42, ram: 0, gpus: [{name: "Legacy GPU", util: 12}]};
        compare(text("systemCpuPercent"), "42%");
        compare(text("systemRamPercent"), "0%");
        compare(text("systemRamDetail"), "Memory capacity unavailable");
        compare(findChild(card, "systemGpu0"), null);
        mockRoot.showGpuStats = true;
        compare(text("systemGpu0"), "GPU · Legacy GPU · 12%");
        compare(text("systemNetworkRates"), "Rx: Unavailable    Tx: Unavailable");
        compare(text("systemDiskRates"), "Read: Unavailable    Write: Unavailable");
    }

    function test_emptyMalformed_data() {
        return [
            {tag: "null", data: null},
            {tag: "empty", data: {}},
            {tag: "wrong types", data: {cpu: "0", ram: false, cpu_model: [], cpu_cores: "8", memory: [], network: "bad", disks: "bad", disk_io: [], gpus: "bad"}},
            {tag: "invalid numbers", data: {cpu: -2, ram: Infinity, cpu_cores: -4, memory: {total_bytes: 0, used_bytes: -1},
                network: {available: true, interfaces: [null, 4, ""], download_bps: -1, upload_bps: "5"},
                disks: [null, {}, 4], disk_io: {available: true, read_bps: NaN}, gpus: [null, {}]}}
        ];
    }
    function test_emptyMalformed(row) {
        mockRoot.sysData = row.data;
        compare(text("systemCpuPercent"), "Unavailable");
        compare(text("systemRamPercent"), "Unavailable");
        compare(text("systemCpuDetail"), "CPU model unavailable · Core count unavailable");
        compare(text("systemInterfaces"), "Interfaces unavailable");
        compare(text("systemNetworkRates"), "Rx: Unavailable    Tx: Unavailable");
        compare(text("systemDiskRates"), "Read: Unavailable    Write: Unavailable");
        verify(!item("systemCpuProgress").visible);
        verify(item("systemDisksEmpty").visible);
        verify(card.implicitHeight > 200 && card.implicitHeight <= 600);
    }

    function test_collectingUsage() {
        mockRoot.sysData = {cpu: null, ram: null};
        compare(text("systemCpuPercent"), "Collecting…");
        compare(text("systemRamPercent"), "Collecting…");
        verify(!item("systemCpuProgress").visible);
        mockRoot.sysData = {cpu: 0, ram: 0};
        compare(text("systemCpuPercent"), "0%");
        compare(text("systemRamPercent"), "0%");
        verify(item("systemCpuProgress").visible);
    }

    function test_unavailableSourcesDoNotShowFakeRates() {
        mockRoot.sysData = {network: {available: false, download_bps: 0, upload_bps: null},
            disk_io: {available: false, read_bps: 2048, write_bps: null},
            disks: [{mount: "<disk>", used_bytes: 10, total_bytes: 1, used_percent: "10"}]};
        compare(text("systemNetworkRates"), "Rx: Unavailable    Tx: Unavailable");
        compare(text("systemDiskRates"), "Read: Unavailable    Write: Unavailable");
        compare(text("systemDiskCapacity0"), "Unavailable");
    }

    function test_monitorPinAndKeyboard() {
        mouseClick(item("systemOpenMonitor"));
        compare(mockRoot.opens, 1);
        mouseClick(item("systemPin"));
        compare(mockRoot.priorityMode, "system");
        verify(card.prioritized);
        compare(item("systemPin").Accessible.name, "Unpin system from panel");
        item("systemPin").forceActiveFocus();
        keyClick(Qt.Key_Space);
        compare(mockRoot.priorityMode, "");
        verify(!card.prioritized);
        item("systemOpenMonitor").forceActiveFocus();
        keyClick(Qt.Key_Space);
        compare(mockRoot.opens, 2);
    }
}
