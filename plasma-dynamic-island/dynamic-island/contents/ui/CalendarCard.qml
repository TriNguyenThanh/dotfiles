pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls as QQC2
import org.kde.kirigami as Kirigami
import org.kde.plasma.components as PlasmaComponents
import org.kde.plasma.workspace.calendar as PlasmaCalendar

Item {
    id: root

    property var islandRoot
    readonly property string uiFont: islandRoot ? islandRoot.uiFont : "sans-serif"
    readonly property var calendarPlugins: islandRoot ? islandRoot.calendarPlugins : []
    property var agenda: []
    property date currentDay: new Date()

    implicitHeight: content.implicitHeight + 24
    height: implicitHeight

    // Plasma's calendar controls follow its dark complementary palette.
    Kirigami.Theme.inherit: false
    Kirigami.Theme.colorSet: Kirigami.Theme.Complementary

    function refreshAgenda() {
        agenda = monthView.daysModel.eventsForDate(monthView.currentDate);
    }

    Rectangle {
        anchors.fill: parent
        radius: 14
        color: "#182226"
        border.width: 1
        border.color: "#2b3a3e"
    }

    HoverHandler {
        onHoveredChanged: {
            if (!root.islandRoot) return;
            if (hovered) root.islandRoot.cancelCollapse();
            else root.islandRoot.scheduleCollapse();
        }
    }

    Timer {
        interval: 60000
        running: true
        repeat: true
        onTriggered: root.currentDay = new Date()
    }

    PlasmaCalendar.EventPluginsManager {
        id: eventPlugins
        enabledPlugins: root.calendarPlugins
        onPluginsChanged: Qt.callLater(root.refreshAgenda)
    }

    Connections {
        target: monthView.daysModel
        function onAgendaUpdated(updatedDate) {
            root.refreshAgenda();
        }
    }

    Column {
        id: content
        anchors.top: parent.top
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.margins: 12
        spacing: 8

        Row {
            width: parent.width
            height: 30

            Text {
                width: parent.width - openButton.width
                anchors.verticalCenter: parent.verticalCenter
                text: "CALENDAR"
                color: "#8fa9ad"
                font.family: root.uiFont
                font.pointSize: Kirigami.Theme.smallFont.pointSize
                font.weight: Font.DemiBold
                font.letterSpacing: 1
            }

            PlasmaComponents.ToolButton {
                id: openButton
                text: "Open calendar"
                icon.name: "view-calendar"
                Accessible.name: text
                onClicked: {
                    if (root.islandRoot) root.islandRoot.activateCalendar();
                }
            }
        }

        PlasmaCalendar.MonthView {
            id: monthView
            width: parent.width
            height: 290
            eventPluginsManager: eventPlugins
            showWeekNumbers: false
            today: root.currentDay
            onCurrentDateChanged: root.refreshAgenda()
            Component.onCompleted: root.refreshAgenda()
        }

        Rectangle {
            width: parent.width
            height: 1
            color: "#2b3a3e"
        }

        Text {
            width: parent.width
            text: monthView.currentDate.toLocaleDateString(Qt.locale(), Locale.LongFormat)
            textFormat: Text.PlainText
            color: "#edf5f5"
            font.family: root.uiFont
            font.pointSize: Kirigami.Theme.defaultFont.pointSize
            font.weight: Font.DemiBold
            wrapMode: Text.WordWrap
        }

        Text {
            width: parent.width
            visible: root.agenda.length === 0
            text: root.calendarPlugins.length === 0
                ? "Enable calendar sources in widget settings to show events."
                : "No events available for this day. Check your calendar sources if events are missing."
            textFormat: Text.PlainText
            color: "#a8b9bd"
            font.family: root.uiFont
            font.pointSize: Kirigami.Theme.defaultFont.pointSize
            wrapMode: Text.WordWrap
        }

        ListView {
            id: agendaView
            width: parent.width
            height: Math.min(contentHeight, 144)
            visible: root.agenda.length > 0
            model: root.agenda
            clip: true
            spacing: 6
            boundsBehavior: Flickable.StopAtBounds
            QQC2.ScrollBar.vertical: QQC2.ScrollBar {}

            delegate: Rectangle {
                id: eventRow
                required property var modelData
                width: agendaView.width
                height: eventText.implicitHeight + 16
                radius: 6
                color: "#223035"
                Accessible.role: Accessible.StaticText
                Accessible.name: eventTime.text + ", " + eventTitle.text

                Rectangle {
                    x: 0
                    y: 8
                    width: 3
                    height: parent.height - 16
                    radius: 1
                    color: eventRow.modelData.eventColor || "#3ddc97"
                }

                Column {
                    id: eventText
                    x: 12
                    y: 8
                    width: parent.width - 24
                    spacing: 3

                    Text {
                        id: eventTime
                        objectName: "calendarEventTime"
                        width: parent.width
                        text: eventRow.modelData.isAllDay ? "All day"
                            : eventRow.modelData.startDateTime.toLocaleTimeString(Qt.locale(), Locale.ShortFormat)
                                + " – " + eventRow.modelData.endDateTime.toLocaleTimeString(Qt.locale(), Locale.ShortFormat)
                        color: "#8fa9ad"
                        font.family: root.uiFont
                        font.pointSize: Kirigami.Theme.smallFont.pointSize
                        textFormat: Text.PlainText
                    }
                    Text {
                        id: eventTitle
                        objectName: "calendarEventTitle"
                        width: parent.width
                        text: eventRow.modelData.title || "Untitled event"
                        color: "#edf5f5"
                        font.family: root.uiFont
                        font.pointSize: Kirigami.Theme.defaultFont.pointSize
                        textFormat: Text.PlainText
                        wrapMode: Text.WordWrap
                    }
                }
            }
        }
    }
}
