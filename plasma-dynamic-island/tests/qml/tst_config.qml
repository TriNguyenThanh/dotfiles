import QtQuick
import QtTest
import "../../dynamic-island/contents/ui" as Island

TestCase {
    id: testCase
    name: "CalendarSettings"
    visible: true
    when: windowShown
    width: 420; height: 300
    property var plugins: []
    Island.CalendarSources {
        id: sources
        width: 400
        enabledPlugins: testCase.plugins
        onPluginsEdited: function (values) { testCase.plugins = values }
    }
    Loader {
        id: generalConfigLoader
        width: 400
        source: "../../dynamic-island/contents/ui/configGeneral.qml"
    }
    function test_resetAfterEdit() {
        var repeater = null
        for (var i = 0; i < sources.children.length; ++i)
            if (typeof sources.children[i].itemAt === "function") repeater = sources.children[i]
        verify(repeater !== null)
        if (repeater.count === 0) skip("No calendar plugins installed")
        var first = repeater.itemAt(0)
        var pluginId = first.model.pluginId
        mouseClick(first)
        tryVerify(function () { return testCase.plugins.indexOf(pluginId) >= 0 })
        testCase.plugins = []
        tryCompare(sources, "enabledPlugins", [])
        tryVerify(function () { return !repeater.itemAt(0).checked })
        testCase.plugins = [pluginId]
        tryVerify(function () { return repeater.itemAt(0).checked })
        testCase.plugins = []
    }
    function test_gpuMonitoringSettingAndNote() {
        tryCompare(generalConfigLoader, "status", Loader.Ready)
        var page = generalConfigLoader.item
        verify(page !== null)
        var slider = findChild(page, "opacitySlider")
        verify(slider !== null && slider.visible)
        compare(slider.from, 0.05)
        var check = findChild(page, "showGpuStatsCheck")
        var note = findChild(page, "gpuBatteryNote")
        verify(check !== null && note !== null)
        compare(page.cfg_showGpuStats, false)
        compare(check.checked, false)
        verify(note.visible)
        verify(note.text.toLowerCase().indexOf("battery") >= 0)
        verify(note.text.toLowerCase().indexOf("awake") >= 0)
        check.checked = true
        compare(page.cfg_showGpuStats, true)
    }
}
