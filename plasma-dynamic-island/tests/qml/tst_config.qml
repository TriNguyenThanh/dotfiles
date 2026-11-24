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
}
