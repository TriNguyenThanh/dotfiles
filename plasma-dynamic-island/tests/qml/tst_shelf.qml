import QtQuick
import QtTest
import "../../dynamic-island/contents/ui"
Item {
 width: 410; height: 600
 QtObject {
  id: state
  property var shelfUrls: []
  property bool interactionHeld: false
  function clearShelf() { shelfUrls = [] }
  function removeShelfUrl(url) { shelfUrls = shelfUrls.filter(x => x !== url) }
  function addShelfUrls(urls) { shelfUrls = shelfUrls.concat(urls) }
  function cancelCollapse() {}
  function scheduleCollapse() {}
 }
 FileShelf { id: shelf; width: 410; islandRoot: state }
 TestCase {
  name: "FileShelf"; when: windowShown
  function init() { state.shelfUrls = ["file:///tmp/a", "file:///tmp/b"]; wait(30) }
  function test_holdAndDestruction() {
   var component = Qt.createComponent("../../dynamic-island/contents/ui/FileShelf.qml")
   compare(component.status, Component.Ready)
   var instance = component.createObject(shelf.parent, {islandRoot: state})
   instance.dragging = true
   instance.holdInteraction(true)
   compare(state.interactionHeld, true)
   instance.holdInteraction(false)
   compare(state.interactionHeld, false)
   instance.holdInteraction(true)
   instance.destroy()
   wait(30)
   compare(state.interactionHeld, false)
  }
  function test_clear() {
   mouseClick(findChild(shelf, "shelfClear"))
   compare(state.shelfUrls.length, 0)
   verify(!findChild(shelf, "shelfClear").enabled)
  }
  function test_remove() {
   mouseClick(findChild(shelf, "shelfRemove"))
   compare(state.shelfUrls.length, 1)
  }
  function test_boundedHeight() {
   state.shelfUrls = Array.from({length: 20}, (_, i) => "file:///tmp/" + i)
   wait(30)
   verify(shelf.implicitHeight < 340)
   compare(shelf.urls.length, 20)
  }
 }
}
