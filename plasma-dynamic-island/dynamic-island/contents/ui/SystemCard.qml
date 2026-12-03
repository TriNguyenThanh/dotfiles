pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls as Controls
import org.kde.kirigami 2.20 as Kirigami
import "../code/system.js" as System

Item {
    id: root
    property var islandRoot
    readonly property bool followPanel: !islandRoot || islandRoot.followPanelTheme !== false
    readonly property color primaryText: followPanel ? Kirigami.Theme.textColor : "#edf5f5"
    readonly property color secondaryText: followPanel ? Qt.rgba(Kirigami.Theme.textColor.r, Kirigami.Theme.textColor.g, Kirigami.Theme.textColor.b, 0.80) : "#c6c6d3"
    readonly property color mutedText: followPanel ? Qt.rgba(Kirigami.Theme.textColor.r, Kirigami.Theme.textColor.g, Kirigami.Theme.textColor.b, 0.62) : "#8a8a9a"
    readonly property string modeId: "system"
    readonly property bool prioritized: !!islandRoot && islandRoot.priorityMode === modeId
    readonly property bool showGpuStats: !!islandRoot && islandRoot.showGpuStats === true
    readonly property string uiFont: islandRoot ? islandRoot.uiFont : "sans-serif"
    readonly property var readings: System.readings(islandRoot ? islandRoot.sysData : null)
    implicitHeight: body.implicitHeight + 28
    height: implicitHeight
    width: parent ? parent.width : 400

    Rectangle {
        anchors.fill: parent
        color: root.followPanel
            ? Qt.rgba(Kirigami.Theme.textColor.r, Kirigami.Theme.textColor.g, Kirigami.Theme.textColor.b, root.prioritized ? 0.14 : 0.09)
            : Qt.rgba(1, 1, 1, root.prioritized ? 0.11 : 0.07)
        radius: 14
        border.width: 0
    }

    Column {
        id: body
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.margins: 14
        spacing: 9

        // Header Row
        Row {
            width: parent.width
            height: 30
            Label {
                width: parent.width - pin.width - openMonitor.width
                anchors.verticalCenter: parent.verticalCenter
                text: "SYSTEM"
                color: root.mutedText
                font.letterSpacing: 1
                font.weight: Font.DemiBold
            }
            Controls.ToolButton {
                id: pin
                objectName: "systemPin"
                width: 32
                height: 30
                enabled: !!root.islandRoot
                Accessible.name: root.prioritized ? "Unpin system from panel" : "Pin system in panel"
                Accessible.checkable: true
                Accessible.checked: root.prioritized
                onClicked: if (root.islandRoot) root.islandRoot.setPriority(root.prioritized ? "" : "system")
                contentItem: Item {
                    PriorityDot {
                        anchors.centerIn: parent
                        prioritized: root.prioritized
                        onClicked: if (root.islandRoot) root.islandRoot.setPriority(root.prioritized ? "" : "system")
                    }
                }
                background: Rectangle {
                    radius: 5
                    color: root.followPanel
                        ? Qt.rgba(Kirigami.Theme.textColor.r, Kirigami.Theme.textColor.g, Kirigami.Theme.textColor.b, pin.hovered ? 0.16 : 0)
                        : (pin.hovered ? "#34343e" : "transparent")
                    border.width: 0
                }
                Controls.ToolTip.visible: hovered
                Controls.ToolTip.text: Accessible.name
            }
            Controls.ToolButton {
                id: openMonitor
                objectName: "systemOpenMonitor"
                text: "Open btop"
                font.family: root.uiFont
                height: 30
                enabled: !!root.islandRoot
                Accessible.name: text
                onClicked: if (root.islandRoot) root.islandRoot.activateSystemMonitor()
                background: Rectangle {
                    radius: 5
                    color: root.followPanel
                        ? Qt.rgba(Kirigami.Theme.textColor.r, Kirigami.Theme.textColor.g, Kirigami.Theme.textColor.b, openMonitor.hovered ? 0.22 : 0.12)
                        : (openMonitor.hovered ? "#454050" : "#303039")
                    border.width: 0
                }
                contentItem: Label {
                    text: openMonitor.text
                    color: root.primaryText
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                }
            }
        }

        // CPU Usage
        Usage {
            width: parent.width
            title: "CPU"
            value: root.readings.cpu
            collecting: root.readings.cpuCollecting
            detail: root.readings.cpuModel + " · " + root.readings.cpuCores
            identifier: "systemCpu"
            accent: "#b8a6ef"
        }

        // RAM Usage
        Usage {
            width: parent.width
            title: "RAM"
            value: root.readings.ram
            collecting: root.readings.ramCollecting
            detail: root.readings.memory === "Unavailable" ? "Memory capacity unavailable" : root.readings.memory + " used"
            extra: root.readings.swap ? "Swap: " + root.readings.swap + " used" : ""
            identifier: "systemRam"
            accent: "#73dfad"
        }

        // Storage Section — Clean, compact, tabular with usage progress bar
        Column {
            id: storageSection
            width: parent.width
            spacing: 4

            Row {
                width: parent.width
                Label {
                    text: "STORAGE"
                    color: root.mutedText
                    font.letterSpacing: 0.5
                    width: parent.width - (root.readings.devices.length > 0 ? (storageDevLbl.implicitWidth + 8) : 0)
                }
                Label {
                    id: storageDevLbl
                    objectName: "systemDiskDevices"
                    visible: root.readings.devices.length > 0
                    text: root.readings.devices
                    color: root.mutedText
                    horizontalAlignment: Text.AlignRight
                }
            }

            Label {
                objectName: "systemDisksEmpty"
                visible: root.readings.disks.length === 0
                width: parent.width
                text: "Disk capacity unavailable"
            }

            Repeater {
                model: root.readings.disks
                delegate: Column {
                    id: diskRow
                    required property var modelData
                    required property int index
                    width: parent.width
                    spacing: 2

                    Row {
                        width: parent.width
                        Label {
                            objectName: "systemDiskMount" + diskRow.index
                            text: diskRow.modelData.mount
                            color: root.primaryText
                            font.weight: Font.DemiBold
                            width: Math.min(parent.width * 0.35, implicitWidth + 8)
                            elide: Text.ElideRight
                        }
                        Label {
                            objectName: "systemDiskCapacity" + diskRow.index
                            width: parent.width - parent.children[0].width
                            text: System.capacity(diskRow.modelData) + (System.capacity(diskRow.modelData) === "Unavailable" || System.percent(diskRow.modelData.used_percent) === null ? "" : " used · " + System.percentLabel(diskRow.modelData.used_percent))
                            horizontalAlignment: Text.AlignRight
                            color: root.secondaryText
                            elide: Text.ElideLeft
                        }
                    }

                    Controls.ProgressBar {
                        id: diskProg
                        width: parent.width
                        height: 4
                        from: 0
                        to: 100
                        value: System.percent(diskRow.modelData.used_percent) || 0
                        visible: value > 0
                        background: Rectangle { radius: 2; color: Qt.rgba(1, 1, 1, 0.08) }
                        contentItem: Item {
                            Rectangle {
                                width: parent.width * (diskProg.value / 100)
                                height: parent.height
                                radius: 2
                                color: diskProg.value > 90 ? "#e57373" : diskProg.value > 75 ? "#ffb74d" : "#4fc3f7"
                            }
                        }
                    }
                }
            }

            Label {
                objectName: "systemDiskRates"
                width: parent.width
                text: "Read: " + root.readings.read + "    Write: " + root.readings.write
                color: root.mutedText
            }
        }

        // Network Section — Compact row header
        Column {
            width: parent.width
            spacing: 3
            Row {
                width: parent.width
                Label {
                    text: "NETWORK"
                    color: root.mutedText
                    font.letterSpacing: 0.5
                    width: parent.width - (ifaceLbl.implicitWidth > 0 ? ifaceLbl.implicitWidth + 8 : 0)
                }
                Label {
                    id: ifaceLbl
                    objectName: "systemInterfaces"
                    text: root.readings.interfaces || "Interfaces unavailable"
                    color: root.mutedText
                    horizontalAlignment: Text.AlignRight
                }
            }
            Label {
                objectName: "systemNetworkRates"
                width: parent.width
                text: "Rx: " + root.readings.download + "    Tx: " + root.readings.upload
                color: root.mutedText
            }
        }

        // GPU Section (opt-in via settings to avoid keeping discrete GPUs awake)
        Repeater {
            model: root.showGpuStats ? root.readings.gpus : []
            delegate: Label {
                required property var modelData
                required property int index
                objectName: "systemGpu" + index
                width: parent.width
                text: "GPU · " + modelData.name + " · " + System.percentLabel(System.percent(modelData.util))
                color: root.mutedText
            }
        }
    }

    component Label: Text {
        textFormat: Text.PlainText
        color: root.secondaryText
        font.family: root.uiFont
        font.pointSize: Kirigami.Theme.defaultFont.pointSize
        elide: Text.ElideRight
        Accessible.role: Accessible.StaticText
        Accessible.name: text
    }

    component Usage: Column {
        id: usage
        property string title
        property var value: null
        property bool collecting: false
        property string detail
        property string extra: ""
        property string identifier
        property color accent
        spacing: 3
        Row {
            width: parent.width
            Label {
                width: parent.width / 2
                text: usage.title
                color: root.primaryText
                font.weight: Font.DemiBold
            }
            Label {
                objectName: usage.identifier + "Percent"
                width: parent.width / 2
                text: usage.collecting ? "Collecting…" : System.percentLabel(usage.value)
                horizontalAlignment: Text.AlignRight
            }
        }
        Label {
            objectName: usage.identifier + "Detail"
            width: parent.width
            text: usage.detail
        }
        Label {
            objectName: usage.identifier + "Extra"
            width: parent.width
            visible: usage.extra.length > 0
            text: usage.extra
        }
        Controls.ProgressBar {
            objectName: usage.identifier + "Progress"
            width: parent.width
            height: 4
            from: 0
            to: 100
            value: usage.value === null ? 0 : usage.value
            visible: usage.value !== null
            Accessible.name: usage.title + " usage"
            Accessible.description: System.percentLabel(usage.value)
            background: Rectangle { radius: 2; color: Qt.rgba(1, 1, 1, 0.08) }
            contentItem: Item {
                Rectangle {
                    width: parent.width * (usage.value === null ? 0 : usage.value / 100)
                    height: parent.height
                    radius: 2
                    color: usage.accent
                }
            }
        }
    }

    HoverHandler {
        onHoveredChanged: {
            if (!root.islandRoot) return
            if (hovered) root.islandRoot.cancelCollapse()
            else root.islandRoot.scheduleCollapse()
        }
    }
}
