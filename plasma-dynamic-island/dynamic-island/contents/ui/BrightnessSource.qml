import QtQuick
import org.kde.plasma.private.brightnesscontrolplugin as Brightness

Item {
    readonly property bool available: control.isBrightnessAvailable
    readonly property var displays: control.displays
    function setBrightness(displayName, value) { control.setBrightness(displayName, Math.round(value)) }
    Brightness.ScreenBrightnessControl { id: control; isSilent: true }
}
