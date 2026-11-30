import QtQuick 2.15
import QtQuick.Controls 2.15
import QtQuick.Layouts 1.15
import org.kde.kirigami 2.20 as Kirigami

Kirigami.FormLayout {
    id: page

    // The cfg_ prefix binds this field to the `userName` entry in config/main.xml.
    property alias cfg_followPanelTheme: followPanelThemeCheck.checked
    property alias cfg_panelOpacity: opacitySlider.value
    property alias cfg_idleDisplayMode: idleDisplayCombo.currentValue
    property alias cfg_dateFormat: dateFormatCombo.currentValue
    property alias cfg_userName: nameField.text
    property alias cfg_showStatusChanges: statusChanges.checked
    property alias cfg_showGpuStats: showGpuStatsCheck.checked
    property var cfg_calendarPlugins: []

    CheckBox {
        id: followPanelThemeCheck
        Kirigami.FormData.label: "Appearance:"
        text: "Match panel and system theme colors"
    }

    RowLayout {
        Kirigami.FormData.label: "Popup opacity:"
        visible: followPanelThemeCheck.checked
        spacing: 8

        Slider {
            id: opacitySlider
            from: 0.15
            to: 1.00
            stepSize: 0.05
            value: 0.65
        }

        Label {
            text: Math.round(opacitySlider.value * 100) + "%"
        }
    }

    ComboBox {
        id: idleDisplayCombo
        Kirigami.FormData.label: "Idle display:"
        textRole: "text"
        valueRole: "value"
        model: [
            { text: "Current Date", value: "date" },
            { text: "Greeting (Hello)", value: "greeting" }
        ]
    }

    ComboBox {
        id: dateFormatCombo
        visible: idleDisplayCombo.currentValue === "date"
        Kirigami.FormData.label: "Date format:"
        textRole: "text"
        valueRole: "value"
        model: [
            { text: "Long (e.g. Tuesday, 24 November 2026)", value: "long" },
            { text: "Medium (e.g. Tue, 24 Nov 2026)", value: "medium" },
            { text: "Short (e.g. 24/11/2026)", value: "short" }
        ]
    }

    CheckBox {
        id: statusChanges
        Kirigami.FormData.label: "Status changes:"
        text: "Show volume, brightness and power changes in the island"
    }

    CheckBox {
        id: showGpuStatsCheck
        objectName: "showGpuStatsCheck"
        Kirigami.FormData.label: "GPU monitoring:"
        text: "Show GPU usage in the System card"
    }

    Label {
        objectName: "gpuBatteryNote"
        Layout.fillWidth: true
        text: "Note: Enabling GPU monitoring periodically polls the GPU, keeping discrete GPUs awake and reducing battery life."
        opacity: 0.7
        wrapMode: Text.WordWrap
        font: Kirigami.Theme.smallFont
    }

    Loader {
        id: calendarSources
        Kirigami.FormData.label: "Calendar sources:"
        source: "CalendarSources.qml"
        onLoaded: item.enabledPlugins = Qt.binding(function () { return page.cfg_calendarPlugins })
    }
    Connections {
        target: calendarSources.item
        function onPluginsEdited(plugins) { page.cfg_calendarPlugins = plugins }
    }
    Label {
        Layout.fillWidth: true
        text: "Manage event calendars in Merkuro Calendar or KOrganizer. The file shelf keeps up to 20 local file references across restarts."
        wrapMode: Text.WordWrap
        opacity: 0.7
    }

    TextField {
        id: nameField
        Kirigami.FormData.label: "What's your name?"
        placeholderText: "Shown in the idle greeting"
    }

    Label {
        visible: nameField.text.trim() === ""
        Layout.fillWidth: true
        text: "Leave empty to use DI_USER_NAME from ~/.config/dynamic-island.env"
        opacity: 0.7
        wrapMode: Text.WordWrap
        font: Kirigami.Theme.smallFont
    }
}
