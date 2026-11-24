pragma Singleton
import QtQuick 2.15

// Single source of truth for pill + card colors (Phase 2).
// Supports adapting to the KDE Plasma panel theme colors when followPanel is enabled.
QtObject {
    id: root

    function blendColors(c1, c2, ratio) {
        return Qt.rgba(
            c1.r * (1 - ratio) + c2.r * ratio,
            c1.g * (1 - ratio) + c2.g * ratio,
            c1.b * (1 - ratio) + c2.b * ratio,
            1.0
        )
    }

    // Pill background dominant color.
    function pillColor(mode, rawAction, isInstalling, isUninstalling, isInstalled, isUninstalled, isMediaOnly, panelColor, followPanel) {
        if (!followPanel || !panelColor) {
            if (mode === "install") {
                var a = String(rawAction || "")
                if (a.indexOf("remov") >= 0 || a.indexOf("uninstall") >= 0)
                    return Qt.rgba(0.75, 0.25, 0.15, 1.0)
                if (a.indexOf("installed") >= 0 || a.indexOf("removed") >= 0)
                    return Qt.rgba(0.15, 0.55, 0.25, 1.0)
                return Qt.rgba(0.12, 0.35, 0.65, 1.0)
            }
            if (mode === "media") return Qt.rgba(0.4, 0.2, 0.5, 1.0)
            if (mode === "llm") return Qt.rgba(0.15, 0.35, 0.4, 1.0)
            if (isInstalling) return Qt.rgba(0.12, 0.35, 0.65, 1.0)
            if (isUninstalling) return Qt.rgba(0.75, 0.25, 0.15, 1.0)
            if (isInstalled) return Qt.rgba(0.15, 0.55, 0.25, 1.0)
            if (isUninstalled) return Qt.rgba(0.6, 0.45, 0.15, 1.0)
            if (isMediaOnly) return Qt.rgba(0.4, 0.2, 0.5, 1.0)
            return Qt.rgba(0.08, 0.08, 0.08, 1.0)
        }

        // When followPanel is active: subtly tint the panel theme color for active states
        var base = Qt.rgba(panelColor.r, panelColor.g, panelColor.b, 1.0)
        if (mode === "install" || isInstalling || isUninstalling) {
            var a2 = String(rawAction || "")
            if (a2.indexOf("remov") >= 0 || a2.indexOf("uninstall") >= 0 || isUninstalling)
                return blendColors(base, Qt.rgba(0.75, 0.25, 0.15, 1.0), 0.28)
            if (a2.indexOf("installed") >= 0 || a2.indexOf("removed") >= 0 || isInstalled)
                return blendColors(base, Qt.rgba(0.15, 0.55, 0.25, 1.0), 0.28)
            return blendColors(base, Qt.rgba(0.12, 0.4, 0.7, 1.0), 0.28)
        }
        if (mode === "media" || isMediaOnly)
            return blendColors(base, Qt.rgba(0.45, 0.22, 0.55, 1.0), 0.25)
        if (mode === "llm")
            return blendColors(base, Qt.rgba(0.12, 0.45, 0.42, 1.0), 0.25)

        return base
    }

    // Pill label color.
    function textColor(isInstalling, isUninstalling, isInstalled, isUninstalled, isMediaOnly, isDefaultState, sysTextColor, followPanel) {
        if (followPanel && sysTextColor) {
            if (isInstalling) return Qt.lighter(sysTextColor, 1.15)
            if (isUninstalling) return "#FF8A80"
            if (isInstalled) return "#81C784"
            return sysTextColor
        }
        if (isInstalling) return "#E8F4FD"
        if (isUninstalling) return "#FDE8E8"
        if (isInstalled) return "#E8F5E8"
        if (isUninstalled) return "#FDF4E8"
        if (isMediaOnly) return "#F4E8FD"
        if (isDefaultState) return "#E0E0E0"
        return "#FFFFFF"
    }

    // Expanded-view card color.
    function cardColor(modeId, installModeActive, rawAction, panelColor, followPanel) {
        if (followPanel && panelColor) {
            var baseCard = Qt.darker(panelColor, 1.08)
            if (modeId === "system") return blendColors(baseCard, Qt.rgba(0.12, 0.35, 0.55, 1.0), 0.2)
            if (modeId === "media") return blendColors(baseCard, Qt.rgba(0.4, 0.2, 0.5, 1.0), 0.2)
            if (modeId === "llm") return blendColors(baseCard, Qt.rgba(0.1, 0.4, 0.35, 1.0), 0.2)
            if (modeId === "install" && installModeActive) return blendColors(baseCard, Qt.rgba(0.12, 0.35, 0.65, 1.0), 0.25)
            return baseCard
        }
        if (modeId === "system") return "#1E4D6B"
        if (modeId === "media") return "#5B2A7A"
        if (modeId === "llm") return "#0D5C56"
        if (modeId === "install") {
            if (!installModeActive) return "#1E4A7A"
            var a = String(rawAction || "")
            if (a.indexOf("remov") >= 0 || a.indexOf("uninstall") >= 0) return "#7A2A2A"
            if (a.indexOf("installed") >= 0 || a.indexOf("removed") >= 0) return "#2A6B45"
            return "#1E4A7A"
        }
        return "#2A5A8C"
    }
}
