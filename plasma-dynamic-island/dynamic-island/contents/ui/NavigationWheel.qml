import QtQuick

WheelHandler {
    property var navigation
    target: null
    acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
    onWheel: function (event) {
        if (!navigation || navigation.blocked || (!event.angleDelta.y && !event.pixelDelta.y)) {
            event.accepted = false;
            return;
        }
        navigation.scroll(event.angleDelta.y, event.pixelDelta.y, event.inverted);
        event.accepted = true;
    }
}
