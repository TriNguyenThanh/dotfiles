import QtQuick
import QtTest
import "../../dynamic-island/contents/ui" as Island

TestCase {
    name: "FunctionNavigation"
    Island.NavigationController { id: navigation }

    function init() {
        navigation.blocked = false
        navigation.currentPage = "dashboard"
        wait(270)
    }

    function test_orderAndWrap() {
        var expected = ["dashboard", "system", "media", "volume", "power", "calendar", "files", "llm", "install"]
        compare(navigation.pages.length, expected.length)
        for (var i = 0; i < expected.length; ++i) {
            compare(navigation.currentIndex, i)
            compare(navigation.currentPage, expected[i])
            compare(navigation.pages[i].key, expected[i])
            verify(navigation.pages[i].label.length > 0)
            navigation.step(1)
        }
        compare(navigation.currentPage, "dashboard")
        navigation.step(-1)
        compare(navigation.currentPage, "install")
    }

    function test_discreteWheelAndNaturalDirection() {
        navigation.scroll(-120, 0, false)
        compare(navigation.currentPage, "system")
        navigation.scroll(120, 0, false)
        compare(navigation.currentPage, "dashboard")
        navigation.scroll(-120, 0, true)
        compare(navigation.currentPage, "install")
        navigation.scroll(120, 0, true)
        compare(navigation.currentPage, "dashboard")
    }

    function test_partialWheelAndReversal() {
        navigation.scroll(-60, 0, false)
        compare(navigation.currentPage, "dashboard")
        navigation.scroll(-60, 0, false)
        compare(navigation.currentPage, "system")
        navigation.scroll(-60, 0, false)
        navigation.scroll(60, 0, false)
        compare(navigation.currentPage, "system")
        navigation.scroll(60, 0, false)
        compare(navigation.currentPage, "dashboard")
    }

    function test_pixelsAndIdleReset() {
        navigation.scroll(0, -20, false)
        compare(navigation.currentPage, "dashboard")
        navigation.scroll(0, -20, false)
        compare(navigation.currentPage, "system")
        navigation.scroll(0, -20, false)
        wait(270)
        navigation.scroll(0, -20, false)
        compare(navigation.currentPage, "system")
        navigation.scroll(0, -20, false)
        compare(navigation.currentPage, "media")
    }

    function test_angleIdleAndInputSourceReset() {
        navigation.scroll(-60, 0, false)
        wait(270)
        navigation.scroll(-60, 0, false)
        compare(navigation.currentPage, "dashboard")
        navigation.scroll(-60, 0, false)
        compare(navigation.currentPage, "system")
        navigation.scroll(-60, 0, false)
        navigation.scroll(0, -20, false)
        compare(navigation.currentPage, "system")
        navigation.scroll(0, -20, false)
        compare(navigation.currentPage, "media")
    }

    function test_blockedInteraction() {
        navigation.blocked = true
        navigation.step(1)
        navigation.scroll(-120, 0, false)
        navigation.scroll(0, -40, false)
        compare(navigation.currentPage, "dashboard")
        navigation.blocked = false
        navigation.scroll(-60, 0, false)
        compare(navigation.currentPage, "dashboard")
        navigation.scroll(-60, 0, false)
        compare(navigation.currentPage, "system")
    }
}
