pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import org.kde.kirigami 2.20 as Kirigami

Item {
    id: root
    property var islandRoot
    readonly property var navigation: islandRoot && islandRoot.pageNavigation ? islandRoot.pageNavigation : fallbackNavigation
    readonly property string currentPage: navigation.currentPage
    readonly property string currentTitle: navigation.pages[navigation.currentIndex].label
    property bool calendarVisited: false
    onCurrentPageChanged: if (currentPage === "calendar") calendarVisited = true

    NavigationController {
        id: fallbackNavigation
    }

    implicitWidth: 410
    implicitHeight: Math.min(680, header.implicitHeight + functionBody.implicitHeight + 30)
    width: implicitWidth
    height: implicitHeight

    readonly property bool followPanel: !islandRoot || islandRoot.followPanelTheme !== false
    readonly property real panelOpacity: (islandRoot && islandRoot.panelOpacity !== undefined) ? islandRoot.panelOpacity : 0.65

    Rectangle {
        anchors.fill: parent
        radius: 18
        // Ultra-translucent glass so KWin's blurred desktop background shines through
        color: root.followPanel
            ? Qt.rgba(Kirigami.Theme.backgroundColor.r, Kirigami.Theme.backgroundColor.g, Kirigami.Theme.backgroundColor.b, 0.15)
            : Qt.rgba(0.08, 0.09, 0.12, 0.20)
        border.color: root.followPanel
            ? Qt.rgba(Kirigami.Theme.textColor.r, Kirigami.Theme.textColor.g, Kirigami.Theme.textColor.b, 0.18)
            : Qt.rgba(1, 1, 1, 0.15)
        border.width: 1
    }

    RowLayout {
        id: header
        objectName: "functionNavigation"
        anchors {
            left: parent.left
            right: parent.right
            top: parent.top
            margins: 10
        }
        spacing: 4
        ToolButton {
            id: backButton
            visible: root.currentPage !== "dashboard"
            text: "←"
            font.pointSize: Kirigami.Theme.defaultFont.pointSize + 3
            Accessible.name: "Back to dashboard"
            onClicked: root.navigation.currentPage = "dashboard"
            ToolTip.visible: hovered
            ToolTip.text: "Back to dashboard"
        }
        NavigationWheel {
            navigation: root.navigation
        }
        ToolButton {
            objectName: "previousFunction"
            text: "‹"
            font.pointSize: Kirigami.Theme.defaultFont.pointSize + 7
            enabled: !root.navigation.blocked
            Accessible.name: "Previous function"
            onClicked: root.navigation.step(-1)
            ToolTip.visible: hovered
            ToolTip.text: "Previous function"
        }
        ColumnLayout {
            Layout.fillWidth: true
            spacing: 1
            Label {
                Layout.fillWidth: true
                text: root.currentTitle
                horizontalAlignment: Text.AlignHCenter
                color: root.followPanel ? Kirigami.Theme.textColor : "#ffffff"
                font.weight: Font.DemiBold
                Accessible.role: Accessible.Heading
            }
        }
        ToolButton {
            objectName: "nextFunction"
            text: "›"
            font.pointSize: Kirigami.Theme.defaultFont.pointSize + 7
            enabled: !root.navigation.blocked
            Accessible.name: "Next function"
            onClicked: root.navigation.step(1)
            ToolTip.visible: hovered
            ToolTip.text: "Next function"
        }
        ToolButton {
            text: "Pin"
            checkable: true
            checked: root.islandRoot && root.islandRoot.popupPinned
            Accessible.name: "Keep island open"
            onToggled: if (root.islandRoot)
                root.islandRoot.popupPinned = checked
        }
        ToolButton {
            text: "×"
            Accessible.name: "Close island"
            onClicked: if (root.islandRoot)
                root.islandRoot.expanded = false
        }
    }

    ScrollView {
        id: viewport
        anchors {
            left: parent.left
            right: parent.right
            top: header.bottom
            bottom: parent.bottom
            margins: 10
        }
        contentWidth: availableWidth
        clip: true
        ScrollBar.horizontal.policy: ScrollBar.AlwaysOff
        Item {
            id: functionBody
            objectName: "functionPage"
            width: viewport.availableWidth
            readonly property var item: root.currentPage === "calendar" ? calendarContainer : pageLoader.item
            readonly property int status: root.currentPage === "calendar" ? calendarLoader.status : pageLoader.status
            implicitHeight: item ? item.implicitHeight : 0
            height: implicitHeight
            Loader {
                id: pageLoader
                width: parent.width
                active: root.currentPage !== "calendar"
                visible: active
                sourceComponent: root.currentPage === "dashboard" ? dashboardPage : root.currentPage === "media" ? mediaPage : ["battery", "volume", "brightness", "power"].indexOf(root.currentPage) >= 0 ? controlsPage : root.currentPage === "files" ? filesPage : root.currentPage === "llm" ? llmPage : root.currentPage === "install" ? installPage : systemPage
            }
            // Native calendar delegates incubate asynchronously. Keep this page
            // alive after its first visit so rapid navigation doesn't interrupt them.
            Item {
                id: calendarContainer
                width: parent.width
                height: implicitHeight
                visible: root.currentPage === "calendar"
                readonly property var item: calendarLoader.item
                readonly property int status: calendarLoader.status
                implicitHeight: item ? item.implicitHeight : calendarError.implicitHeight + 24
                Loader {
                    id: calendarLoader
                    anchors.fill: parent
                    active: root.calendarVisited
                    source: "CalendarCard.qml"
                    onLoaded: item.islandRoot = root.islandRoot
                }
                Label {
                    id: calendarError
                    width: parent.width
                    padding: 12
                    visible: calendarLoader.status === Loader.Error
                    text: "Calendar is unavailable. Install the Plasma calendar components."
                    color: "#c3c3ce"
                    wrapMode: Text.WordWrap
                }
            }
        }
    }

    Component {
        id: dashboardPage
        DashboardCard {
            islandRoot: root.islandRoot
        }
    }
    Component {
        id: systemPage
        SystemCard {
            islandRoot: root.islandRoot
        }
    }
    Component {
        id: mediaPage
        MediaCard {
            islandRoot: root.islandRoot
        }
    }
    Component {
        id: controlsPage
        DesktopControls {
            islandRoot: root.islandRoot
            displayMode: root.currentPage === "power" ? "power" : root.currentPage
        }
    }
    Component {
        id: filesPage
        FileShelf {
            islandRoot: root.islandRoot
        }
    }
    Component {
        id: llmPage
        AppletCard {
            islandRoot: root.islandRoot
            modeId: "llm"
            title: "Local LLM"
            alwaysShow: true
            active: islandRoot && islandRoot.llmModeActive
            cardColor: ModeColors.cardColor("llm", false, "", Kirigami.Theme.backgroundColor, root.followPanel)
            contentComponent: llmBody
        }
    }
    Component {
        id: installPage
        AppletCard {
            islandRoot: root.islandRoot
            modeId: "install"
            title: "Packages"
            alwaysShow: true
            active: islandRoot && islandRoot.installModeActive
            cardColor: ModeColors.cardColor("install", islandRoot && islandRoot.installModeActive, String((islandRoot && islandRoot.installData && islandRoot.installData.action) || ""), Kirigami.Theme.backgroundColor, root.followPanel)
            contentComponent: installBody
        }
    }

    Component {
        id: llmBody
        Column {
            id: llmContent
            spacing: 2
            width: parent ? parent.width : 360
            property bool live: root.islandRoot && root.islandRoot.llmModeActive
            property var l: root.islandRoot ? root.islandRoot.llmData : ({})
            Text {
                width: parent.width
                text: llmContent.live ? ((llmContent.l.model || "Model") + "  ·  " + (llmContent.l.runner || "?") + "  ·  ctx " + (llmContent.l.context || "—")) : "No local models detected"
                color: llmContent.live ? "#FFFFFF" : Qt.rgba(1, 1, 1, 0.55)
                font.pointSize: Kirigami.Theme.defaultFont.pointSize
                font.weight: llmContent.live ? Font.DemiBold : Font.Medium
                wrapMode: Text.WordWrap
                maximumLineCount: 2
                font.family: root.islandRoot ? root.islandRoot.uiFont : (Kirigami.Theme.defaultFont.family || "sans-serif")
            }
            Text {
                width: parent.width
                visible: llmContent.live
                text: {
                    var sizeMb = Number(llmContent.l.ram_mb || llmContent.l.size_mb || 0);
                    var sizeLabel = sizeMb >= 1024 ? (sizeMb / 1024).toFixed(2) + " GB" : Math.round(sizeMb) + " MB";
                    var phase = String(llmContent.l.phase || "idle");
                    var tps = Number(llmContent.l.tokens_per_second || 0);
                    var phaseTxt;
                    if (phase === "idle")
                        phaseTxt = "idle";
                    else if (tps > 0)
                        phaseTxt = tps.toFixed(1) + " tok/s";
                    else
                        phaseTxt = "processing";
                    return "CPU " + Math.round(Number(llmContent.l.cpu || 0)) + "%" + " · RAM " + sizeLabel + " · GPU " + Math.round(Number(llmContent.l.gpu || 0)) + "%" + " · " + phaseTxt;
                }
                color: Qt.rgba(1, 1, 1, 0.8)
                font.pointSize: Kirigami.Theme.smallFont.pointSize
                wrapMode: Text.WordWrap
                maximumLineCount: 2
                font.family: root.islandRoot ? root.islandRoot.uiFont : (Kirigami.Theme.defaultFont.family || "sans-serif")
            }
        }
    }

    Component {
        id: installBody
        Column {
            id: installContent
            spacing: 2
            width: parent ? parent.width : 360
            property bool live: root.islandRoot && root.islandRoot.installModeActive
            property var i: root.islandRoot ? root.islandRoot.installData : ({})
            Text {
                width: parent.width
                text: installContent.live ? ((installContent.i.action || "") + " " + (installContent.i.package || "")).trim() : "No current installations occurring"
                color: installContent.live ? "#FFFFFF" : Qt.rgba(1, 1, 1, 0.55)
                font.pointSize: Kirigami.Theme.defaultFont.pointSize
                font.weight: installContent.live ? Font.DemiBold : Font.Medium
                elide: Text.ElideRight
                maximumLineCount: 1
                font.family: root.islandRoot ? root.islandRoot.uiFont : (Kirigami.Theme.defaultFont.family || "sans-serif")
            }
            Text {
                width: parent.width
                text: installContent.live ? (installContent.i.command || "") : ""
                visible: installContent.live && text.length > 0
                color: Qt.rgba(1, 1, 1, 0.55)
                font.pointSize: Kirigami.Theme.smallFont.pointSize
                wrapMode: Text.WrapAnywhere
                maximumLineCount: 2
                elide: Text.ElideRight
                font.family: root.islandRoot ? root.islandRoot.uiFont : (Kirigami.Theme.defaultFont.family || "sans-serif")
            }
        }
    }

    HoverHandler {
        onHoveredChanged: {
            if (!root.islandRoot)
                return;
            if (hovered)
                root.islandRoot.cancelCollapse();
            else
                root.islandRoot.scheduleCollapse();
        }
    }
}
