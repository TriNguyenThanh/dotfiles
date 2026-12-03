import QtQuick
import QtTest
import "../../dynamic-island/contents/ui" as Island

TestCase {
    name: "FunctionNavigation"
    Island.NavigationController { id: navigation }

    function init() {
        navigation.currentPage = "dashboard"
    }

    function test_pageRegistryAndIndex() {
        var expected = ["dashboard", "system", "media", "volume", "power", "calendar", "files", "llm", "install"]
        compare(navigation.pages.length, expected.length)
        for (var i = 0; i < expected.length; ++i) {
            navigation.currentPage = expected[i]
            compare(navigation.currentIndex, i)
            compare(navigation.currentPage, expected[i])
            verify(navigation.pages[i].label.length > 0)
        }
        navigation.currentPage = "nonexistent"
        compare(navigation.currentIndex, 0)
    }
}
