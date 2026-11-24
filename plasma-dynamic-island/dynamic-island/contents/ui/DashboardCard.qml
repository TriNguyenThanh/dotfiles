pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import org.kde.kirigami 2.20 as Kirigami

Item {
    id: root
    property var islandRoot
    readonly property var navigation: islandRoot && islandRoot.pageNavigation ? islandRoot.pageNavigation : null
    readonly property bool followPanel: !islandRoot || islandRoot.followPanelTheme !== false

    implicitWidth: 380
    implicitHeight: layout.implicitHeight
    width: implicitWidth
    height: implicitHeight

    function selectPage(pageKey) {
        if (navigation) {
            navigation.currentPage = pageKey
        }
    }

    ColumnLayout {
        id: layout
        anchors {
            left: parent.left
            right: parent.right
            top: parent.top
        }
        spacing: 12

        // System Overview Widget
        Rectangle {
            Layout.fillWidth: true
            implicitHeight: sysRow.implicitHeight + 20
            radius: 12
            color: sysMouse.containsMouse
                ? (root.followPanel ? Qt.rgba(Kirigami.Theme.textColor.r, Kirigami.Theme.textColor.g, Kirigami.Theme.textColor.b, 0.12) : Qt.rgba(1, 1, 1, 0.12))
                : (root.followPanel ? Qt.rgba(Kirigami.Theme.textColor.r, Kirigami.Theme.textColor.g, Kirigami.Theme.textColor.b, 0.04) : Qt.rgba(1, 1, 1, 0.04))
            border.color: sysMouse.containsMouse
                ? (root.followPanel ? Qt.rgba(Kirigami.Theme.textColor.r, Kirigami.Theme.textColor.g, Kirigami.Theme.textColor.b, 0.25) : Qt.rgba(1, 1, 1, 0.22))
                : (root.followPanel ? Qt.rgba(Kirigami.Theme.textColor.r, Kirigami.Theme.textColor.g, Kirigami.Theme.textColor.b, 0.08) : Qt.rgba(1, 1, 1, 0.08))

            Behavior on color { ColorAnimation { duration: 150 } }
            Behavior on border.color { ColorAnimation { duration: 150 } }

            MouseArea {
                id: sysMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: root.selectPage("system")
            }

            RowLayout {
                id: sysRow
                anchors {
                    left: parent.left
                    right: parent.right
                    top: parent.top
                    margins: 10
                }
                spacing: 12

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 2
                    RowLayout {
                        spacing: 6
                        Label {
                            text: "System"
                            font.bold: true
                            font.pointSize: Kirigami.Theme.defaultFont.pointSize
                            color: root.followPanel ? Kirigami.Theme.textColor : "#ffffff"
                        }
                        Label {
                            text: "›"
                            font.pointSize: Kirigami.Theme.defaultFont.pointSize
                            color: root.followPanel ? Qt.rgba(Kirigami.Theme.textColor.r, Kirigami.Theme.textColor.g, Kirigami.Theme.textColor.b, 0.5) : "#888888"
                        }
                    }

                    RowLayout {
                        spacing: 14
                        Layout.topMargin: 4
                        // CPU
                        ColumnLayout {
                            spacing: 1
                            Label {
                                text: "CPU"
                                font.pointSize: Kirigami.Theme.smallFont.pointSize
                                color: root.followPanel ? Qt.rgba(Kirigami.Theme.textColor.r, Kirigami.Theme.textColor.g, Kirigami.Theme.textColor.b, 0.6) : "#999999"
                            }
                            Label {
                                readonly property var cpuVal: (root.islandRoot && root.islandRoot.sysData && root.islandRoot.sysData.cpu !== undefined) ? root.islandRoot.sysData.cpu : null
                                text: cpuVal !== null ? (Math.round(cpuVal) + "%") : "—"
                                font.bold: true
                                font.pointSize: Kirigami.Theme.defaultFont.pointSize
                                color: root.followPanel ? Kirigami.Theme.textColor : "#ffffff"
                            }
                        }
                        // RAM
                        ColumnLayout {
                            spacing: 1
                            Label {
                                text: "RAM"
                                font.pointSize: Kirigami.Theme.smallFont.pointSize
                                color: root.followPanel ? Qt.rgba(Kirigami.Theme.textColor.r, Kirigami.Theme.textColor.g, Kirigami.Theme.textColor.b, 0.6) : "#999999"
                            }
                            Label {
                                readonly property var ramVal: (root.islandRoot && root.islandRoot.sysData && root.islandRoot.sysData.ram !== undefined) ? root.islandRoot.sysData.ram : null
                                text: ramVal !== null ? (Math.round(ramVal) + "%") : "—"
                                font.bold: true
                                font.pointSize: Kirigami.Theme.defaultFont.pointSize
                                color: root.followPanel ? Kirigami.Theme.textColor : "#ffffff"
                            }
                        }
                        // Disk
                        ColumnLayout {
                            spacing: 1
                            Label {
                                text: "Disk"
                                font.pointSize: Kirigami.Theme.smallFont.pointSize
                                color: root.followPanel ? Qt.rgba(Kirigami.Theme.textColor.r, Kirigami.Theme.textColor.g, Kirigami.Theme.textColor.b, 0.6) : "#999999"
                            }
                            Label {
                                readonly property var storage: root.islandRoot && root.islandRoot.sysData ? root.islandRoot.sysData.storage : null
                                readonly property var rootStorage: (storage && storage.root && storage.root.percent !== undefined) ? storage.root.percent : null
                                text: rootStorage !== null ? (Math.round(rootStorage) + "%") : "—"
                                font.bold: true
                                font.pointSize: Kirigami.Theme.defaultFont.pointSize
                                color: root.followPanel ? Kirigami.Theme.textColor : "#ffffff"
                            }
                        }
                    }
                }

                Label {
                    text: "Details"
                    font.pointSize: Kirigami.Theme.defaultFont.pointSize
                    color: root.followPanel ? Kirigami.Theme.highlightColor : "#3DDC97"
                    Layout.alignment: Qt.AlignRight | Qt.AlignVCenter
                }
            }
        }

        // Now Playing / Media Widget
        Rectangle {
            Layout.fillWidth: true
            implicitHeight: mediaRow.implicitHeight + 20
            radius: 12
            color: mediaMouse.containsMouse
                ? (root.followPanel ? Qt.rgba(Kirigami.Theme.textColor.r, Kirigami.Theme.textColor.g, Kirigami.Theme.textColor.b, 0.12) : Qt.rgba(1, 1, 1, 0.12))
                : (root.followPanel ? Qt.rgba(Kirigami.Theme.textColor.r, Kirigami.Theme.textColor.g, Kirigami.Theme.textColor.b, 0.04) : Qt.rgba(1, 1, 1, 0.04))
            border.color: mediaMouse.containsMouse
                ? (root.followPanel ? Qt.rgba(Kirigami.Theme.textColor.r, Kirigami.Theme.textColor.g, Kirigami.Theme.textColor.b, 0.25) : Qt.rgba(1, 1, 1, 0.22))
                : (root.followPanel ? Qt.rgba(Kirigami.Theme.textColor.r, Kirigami.Theme.textColor.g, Kirigami.Theme.textColor.b, 0.08) : Qt.rgba(1, 1, 1, 0.08))

            Behavior on color { ColorAnimation { duration: 150 } }
            Behavior on border.color { ColorAnimation { duration: 150 } }

            MouseArea {
                id: mediaMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: root.selectPage("media")
            }

            RowLayout {
                id: mediaRow
                anchors {
                    left: parent.left
                    right: parent.right
                    top: parent.top
                    margins: 10
                }
                spacing: 12

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 3
                    RowLayout {
                        spacing: 6
                        Label {
                            text: "Media"
                            font.bold: true
                            font.pointSize: Kirigami.Theme.defaultFont.pointSize
                            color: root.followPanel ? Kirigami.Theme.textColor : "#ffffff"
                        }
                        Label {
                            text: "›"
                            font.pointSize: Kirigami.Theme.defaultFont.pointSize
                            color: root.followPanel ? Qt.rgba(Kirigami.Theme.textColor.r, Kirigami.Theme.textColor.g, Kirigami.Theme.textColor.b, 0.5) : "#888888"
                        }
                    }

                    Label {
                        Layout.fillWidth: true
                        readonly property var player: root.islandRoot ? root.islandRoot.currentMediaPlayer : null
                        text: (player && player.track) ? (player.track + (player.artist ? " — " + player.artist : "")) : "No media playing"
                        font.pointSize: Kirigami.Theme.defaultFont.pointSize
                        color: (player && player.track)
                            ? (root.followPanel ? Kirigami.Theme.textColor : "#ffffff")
                            : (root.followPanel ? Qt.rgba(Kirigami.Theme.textColor.r, Kirigami.Theme.textColor.g, Kirigami.Theme.textColor.b, 0.6) : "#888888")
                        elide: Text.ElideRight
                    }
                }

                Label {
                    text: "Details"
                    font.pointSize: Kirigami.Theme.defaultFont.pointSize
                    color: root.followPanel ? Kirigami.Theme.highlightColor : "#3DDC97"
                    Layout.alignment: Qt.AlignRight | Qt.AlignVCenter
                }
            }
        }

        // Quick Controls & Audio (Volume & Power/Brightness)
        RowLayout {
            Layout.fillWidth: true
            spacing: 10

            // Volume tile
            Rectangle {
                Layout.fillWidth: true
                implicitHeight: 64
                radius: 12
                color: volMouse.containsMouse
                    ? (root.followPanel ? Qt.rgba(Kirigami.Theme.textColor.r, Kirigami.Theme.textColor.g, Kirigami.Theme.textColor.b, 0.12) : Qt.rgba(1, 1, 1, 0.12))
                    : (root.followPanel ? Qt.rgba(Kirigami.Theme.textColor.r, Kirigami.Theme.textColor.g, Kirigami.Theme.textColor.b, 0.06) : Qt.rgba(1, 1, 1, 0.05))
                border.color: volMouse.containsMouse
                    ? (root.followPanel ? Qt.rgba(Kirigami.Theme.textColor.r, Kirigami.Theme.textColor.g, Kirigami.Theme.textColor.b, 0.25) : Qt.rgba(1, 1, 1, 0.22))
                    : (root.followPanel ? Qt.rgba(Kirigami.Theme.textColor.r, Kirigami.Theme.textColor.g, Kirigami.Theme.textColor.b, 0.10) : Qt.rgba(1, 1, 1, 0.10))

                MouseArea {
                    id: volMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.selectPage("volume")
                }

                ColumnLayout {
                    anchors {
                        fill: parent
                        margins: 10
                    }
                    spacing: 2
                    Label {
                        text: "Volume"
                        font.pointSize: Kirigami.Theme.smallFont.pointSize
                        color: root.followPanel ? Qt.rgba(Kirigami.Theme.textColor.r, Kirigami.Theme.textColor.g, Kirigami.Theme.textColor.b, 0.6) : "#999999"
                    }
                    Label {
                        readonly property var audio: (root.islandRoot && root.islandRoot.desktopStatus) ? root.islandRoot.desktopStatus.audio : null
                        text: (audio && audio.percent !== undefined) ? (Math.round(audio.percent) + "%") : "—"
                        font.bold: true
                        font.pointSize: Kirigami.Theme.defaultFont.pointSize + 1
                        color: root.followPanel ? Kirigami.Theme.textColor : "#ffffff"
                    }
                }
            }

            // Power & Brightness combined tile
            Rectangle {
                Layout.fillWidth: true
                implicitHeight: 64
                radius: 12
                color: powerMouse.containsMouse
                    ? (root.followPanel ? Qt.rgba(Kirigami.Theme.textColor.r, Kirigami.Theme.textColor.g, Kirigami.Theme.textColor.b, 0.12) : Qt.rgba(1, 1, 1, 0.12))
                    : (root.followPanel ? Qt.rgba(Kirigami.Theme.textColor.r, Kirigami.Theme.textColor.g, Kirigami.Theme.textColor.b, 0.06) : Qt.rgba(1, 1, 1, 0.05))
                border.color: powerMouse.containsMouse
                    ? (root.followPanel ? Qt.rgba(Kirigami.Theme.textColor.r, Kirigami.Theme.textColor.g, Kirigami.Theme.textColor.b, 0.25) : Qt.rgba(1, 1, 1, 0.22))
                    : (root.followPanel ? Qt.rgba(Kirigami.Theme.textColor.r, Kirigami.Theme.textColor.g, Kirigami.Theme.textColor.b, 0.10) : Qt.rgba(1, 1, 1, 0.10))

                MouseArea {
                    id: powerMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.selectPage("power")
                }

                ColumnLayout {
                    anchors {
                        fill: parent
                        margins: 10
                    }
                    spacing: 2
                    Label {
                        text: "Display & Battery"
                        font.pointSize: Kirigami.Theme.smallFont.pointSize
                        color: root.followPanel ? Qt.rgba(Kirigami.Theme.textColor.r, Kirigami.Theme.textColor.g, Kirigami.Theme.textColor.b, 0.6) : "#999999"
                    }
                    RowLayout {
                        spacing: 8
                        Label {
                            readonly property var bri: (root.islandRoot && root.islandRoot.desktopStatus) ? root.islandRoot.desktopStatus.brightness : null
                            text: "Bri: " + ((bri && bri.percent !== undefined) ? (Math.round(bri.percent) + "%") : "—")
                            font.bold: true
                            font.pointSize: Kirigami.Theme.defaultFont.pointSize
                            color: root.followPanel ? Kirigami.Theme.textColor : "#ffffff"
                        }
                        Label {
                            text: "·"
                            color: root.followPanel ? Qt.rgba(Kirigami.Theme.textColor.r, Kirigami.Theme.textColor.g, Kirigami.Theme.textColor.b, 0.4) : "#777777"
                        }
                        Label {
                            readonly property var bat: (root.islandRoot && root.islandRoot.desktopStatus) ? root.islandRoot.desktopStatus.battery : null
                            text: "Bat: " + ((bat && bat.percent !== undefined) ? (Math.round(bat.percent) + "%") : "AC")
                            font.bold: true
                            font.pointSize: Kirigami.Theme.defaultFont.pointSize
                            color: root.followPanel ? Kirigami.Theme.textColor : "#ffffff"
                        }
                    }
                }
            }
        }

        // Additional Services (Calendar & Files Shelf)
        RowLayout {
            Layout.fillWidth: true
            spacing: 10

            // Calendar tile
            Rectangle {
                Layout.fillWidth: true
                implicitHeight: 56
                radius: 12
                color: calMouse.containsMouse
                    ? (root.followPanel ? Qt.rgba(Kirigami.Theme.textColor.r, Kirigami.Theme.textColor.g, Kirigami.Theme.textColor.b, 0.12) : Qt.rgba(1, 1, 1, 0.12))
                    : (root.followPanel ? Qt.rgba(Kirigami.Theme.textColor.r, Kirigami.Theme.textColor.g, Kirigami.Theme.textColor.b, 0.06) : Qt.rgba(1, 1, 1, 0.05))
                border.color: calMouse.containsMouse
                    ? (root.followPanel ? Qt.rgba(Kirigami.Theme.textColor.r, Kirigami.Theme.textColor.g, Kirigami.Theme.textColor.b, 0.25) : Qt.rgba(1, 1, 1, 0.22))
                    : (root.followPanel ? Qt.rgba(Kirigami.Theme.textColor.r, Kirigami.Theme.textColor.g, Kirigami.Theme.textColor.b, 0.10) : Qt.rgba(1, 1, 1, 0.10))

                MouseArea {
                    id: calMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.selectPage("calendar")
                }

                RowLayout {
                    anchors {
                        fill: parent
                        margins: 10
                    }
                    spacing: 8
                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 1
                        Label {
                            text: "Calendar"
                            font.bold: true
                            font.pointSize: Kirigami.Theme.defaultFont.pointSize
                            color: root.followPanel ? Kirigami.Theme.textColor : "#ffffff"
                        }
                        Label {
                            text: "Events & Agenda"
                            font.pointSize: Kirigami.Theme.smallFont.pointSize
                            color: root.followPanel ? Qt.rgba(Kirigami.Theme.textColor.r, Kirigami.Theme.textColor.g, Kirigami.Theme.textColor.b, 0.6) : "#999999"
                        }
                    }
                    Label {
                        text: "›"
                        font.pointSize: Kirigami.Theme.defaultFont.pointSize + 1
                        color: root.followPanel ? Qt.rgba(Kirigami.Theme.textColor.r, Kirigami.Theme.textColor.g, Kirigami.Theme.textColor.b, 0.5) : "#888888"
                    }
                }
            }

            // Files Shelf tile
            Rectangle {
                Layout.fillWidth: true
                implicitHeight: 56
                radius: 12
                color: fileMouse.containsMouse
                    ? (root.followPanel ? Qt.rgba(Kirigami.Theme.textColor.r, Kirigami.Theme.textColor.g, Kirigami.Theme.textColor.b, 0.12) : Qt.rgba(1, 1, 1, 0.12))
                    : (root.followPanel ? Qt.rgba(Kirigami.Theme.textColor.r, Kirigami.Theme.textColor.g, Kirigami.Theme.textColor.b, 0.06) : Qt.rgba(1, 1, 1, 0.05))
                border.color: fileMouse.containsMouse
                    ? (root.followPanel ? Qt.rgba(Kirigami.Theme.textColor.r, Kirigami.Theme.textColor.g, Kirigami.Theme.textColor.b, 0.25) : Qt.rgba(1, 1, 1, 0.22))
                    : (root.followPanel ? Qt.rgba(Kirigami.Theme.textColor.r, Kirigami.Theme.textColor.g, Kirigami.Theme.textColor.b, 0.10) : Qt.rgba(1, 1, 1, 0.10))

                MouseArea {
                    id: fileMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.selectPage("files")
                }

                RowLayout {
                    anchors {
                        fill: parent
                        margins: 10
                    }
                    spacing: 8
                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 1
                        Label {
                            text: "Files Shelf"
                            font.bold: true
                            font.pointSize: Kirigami.Theme.defaultFont.pointSize
                            color: root.followPanel ? Kirigami.Theme.textColor : "#ffffff"
                        }
                        Label {
                            readonly property int count: (root.islandRoot && root.islandRoot.shelfUrls) ? root.islandRoot.shelfUrls.length : 0
                            text: count > 0 ? (count + " dropped") : "Drag & drop files"
                            font.pointSize: Kirigami.Theme.smallFont.pointSize
                            color: root.followPanel ? Qt.rgba(Kirigami.Theme.textColor.r, Kirigami.Theme.textColor.g, Kirigami.Theme.textColor.b, 0.6) : "#999999"
                        }
                    }
                    Label {
                        text: "›"
                        font.pointSize: Kirigami.Theme.defaultFont.pointSize + 1
                        color: root.followPanel ? Qt.rgba(Kirigami.Theme.textColor.r, Kirigami.Theme.textColor.g, Kirigami.Theme.textColor.b, 0.5) : "#888888"
                    }
                }
            }
        }
    }
}
