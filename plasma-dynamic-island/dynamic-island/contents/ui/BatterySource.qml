import QtQuick
import org.kde.plasma.private.battery as Battery
import org.kde.plasma.private.batterymonitor as BM

Item {
    id: root
    readonly property bool available: battery.hasInternalBatteries
    readonly property int percent: battery.percent
    readonly property bool pluggedIn: battery.pluggedIn
    readonly property bool charging: battery.state === Battery.BatteryControlModel.Charging
    Battery.BatteryControlModel { id: battery }

    readonly property bool hasPowerProfiles: ppc.isPowerProfileDaemonInstalled && ppc.profiles.length > 0
    readonly property var profiles: ppc.profiles
    readonly property string activeProfile: ppc.activeProfile || ppc.configuredProfile || "balanced"

    function setProfile(profileName) {
        if (ppc) {
            ppc.setProfile(profileName)
        }
    }

    BM.PowerProfilesControl {
        id: ppc
    }
}
