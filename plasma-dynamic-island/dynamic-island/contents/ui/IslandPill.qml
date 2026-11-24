import QtQuick 2.15
import QtQuick.Layouts 1.15
import org.kde.kirigami 2.20 as Kirigami
import "../code/shelf.js" as Shelf

// Compact-representation shell for the pill: background + rim + texture +
// visualizer + progress + label + animations. Extracted from main.qml (Phase 2).
// Reads shared state from `islandRoot`; visual colors come from ModeColors so the
// pill, cards and text share one mapping.
Item {
    id: mainContainer

    property var islandRoot

    NavigationWheel { navigation: mainContainer.islandRoot ? mainContainer.islandRoot.pageNavigation : null }

    function localDropUrls(urls) {
        var values = []
        for (var i = 0; i < urls.length; ++i) values.push(String(urls[i]))
        return Shelf.add([], values)
    }

    Layout.fillWidth: false
    Layout.fillHeight: false
    Layout.preferredWidth: islandRoot ? islandRoot.animatedWidth : 200
    Layout.preferredHeight: islandRoot ? islandRoot.fixedHeight : 48
    Layout.minimumWidth: islandRoot ? islandRoot.minWidth : 120
    Layout.maximumWidth: islandRoot ? islandRoot.maxWidth : 650
    Layout.minimumHeight: islandRoot ? islandRoot.fixedHeight : 48
    Layout.maximumHeight: islandRoot ? islandRoot.fixedHeight : 48
    width: islandRoot ? islandRoot.animatedWidth : 200
    height: islandRoot ? islandRoot.fixedHeight : 48

    Rectangle {
        id: background
        anchors.fill: parent
        radius: height / 2 + 3
        clip: true

        readonly property bool followPanel: !islandRoot || islandRoot.followPanelTheme !== false
        readonly property real panelOpacity: islandRoot ? islandRoot.panelOpacity : 0.75

        property color dominantColor: islandRoot
            ? ModeColors.pillColor(
                islandRoot.priorityMode,
                String((islandRoot.installData && islandRoot.installData.action) || ""),
                islandRoot.isInstalling,
                islandRoot.isUninstalling,
                islandRoot.isInstalled,
                islandRoot.isUninstalled,
                islandRoot.isMediaOnly,
                Kirigami.Theme.backgroundColor,
                followPanel
            )
            : (followPanel ? Kirigami.Theme.backgroundColor : Qt.rgba(0.08, 0.08, 0.08, 1.0))

        border.width: followPanel ? 1 : 0
        border.color: followPanel
            ? (hovered ? Qt.rgba(Kirigami.Theme.highlightColor.r, Kirigami.Theme.highlightColor.g, Kirigami.Theme.highlightColor.b, 0.45)
                       : Qt.rgba(Kirigami.Theme.textColor.r, Kirigami.Theme.textColor.g, Kirigami.Theme.textColor.b, 0.15))
            : Qt.darker(Qt.lighter(dominantColor, 1.2), 1.2)

        color: followPanel
            ? Qt.rgba(dominantColor.r, dominantColor.g, dominantColor.b, hovered ? Math.min(1.0, panelOpacity + 0.15) : panelOpacity)
            : dominantColor

        opacity: followPanel ? 1.0 : (hovered ? 1.0 : 0.9)
        scale: hovered ? 1.02 : 1.0

        Behavior on scale {
            NumberAnimation { duration: 250; easing.type: Easing.OutCubic }
        }
        Behavior on opacity {
            NumberAnimation { duration: 250; easing.type: Easing.OutCubic }
        }

        property bool hovered: false

        MouseArea {
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor

            onEntered: {
                background.hovered = true
                if (islandRoot) { islandRoot.pillHovered = true; islandRoot.openExpanded() }
            }
            onExited: {
                background.hovered = false
                if (islandRoot) { islandRoot.pillHovered = false; islandRoot.scheduleCollapse() }
            }

            onClicked: {
                if (!islandRoot) return
                if (islandRoot.priorityMode === "install")
                    islandRoot.activateInstallTerminal()
                else if (islandRoot.priorityMode === "media")
                    islandRoot.activateMediaPlayer()
                else if (islandRoot.priorityMode === "system")
                    islandRoot.activateSystemMonitor()
                else if (islandRoot.priorityMode === "idle") {
                    if (islandRoot.idleDisplayMode === "date")
                        islandRoot.activateCalendar()
                    else
                        islandRoot.activateSystemMonitor()
                }
            }
        }
    }

    DropArea {
        anchors.fill: parent
        onEntered: function (drag) {
            var files = mainContainer.localDropUrls(drag.urls)
            drag.accepted = files.length > 0
            if (drag.accepted && islandRoot) {
                islandRoot.pillDropActive = true
                islandRoot.openShelf()
            }
        }
        onExited: if (islandRoot) islandRoot.pillDropActive = false
        onDropped: function (drop) {
            var files = mainContainer.localDropUrls(drop.urls)
            if (files.length > 0 && islandRoot) {
                islandRoot.addShelfUrls(files)
                islandRoot.openShelf()
                drop.accept(Qt.CopyAction)
            } else drop.accepted = false
            if (islandRoot) islandRoot.pillDropActive = false
        }
    }

    FlowingRim {
        anchors.centerIn: parent
        z: 999
        dominantColor: background.dominantColor
        hovered: background.hovered
        rimThickness: background.followPanel ? 2.5 : 5.5
        pillWidth: islandRoot ? islandRoot.width : 0
        pillHeight: islandRoot ? islandRoot.height : 0
        pillActive: islandRoot ? islandRoot.visible : false
        visible: !background.followPanel || background.hovered || (islandRoot && (islandRoot.isInstalling || islandRoot.isUninstalling || islandRoot.isMediaOnly))
    }

    TextureOverlay {
        anchors.fill: background
        radius: background.radius
        opacity: background.followPanel ? 0.35 : 1.0
    }

    // Media visualizer — shown only when the pill is actually showing media
    MediaVisualizer {
        anchors.left: parent.left
        anchors.verticalCenter: parent.verticalCenter
        anchors.leftMargin: 16
        z: 3
        active: islandRoot ? islandRoot.isMediaOnly : false
        targetSink: (islandRoot && islandRoot.desktopStatus && islandRoot.desktopStatus.audio) ? islandRoot.desktopStatus.audio.sink : null
    }

    // Install/uninstall progress — inset track + sliding thumb (stays inside pill caps)
    InstallProgress {
        anchors.left: background.left
        anchors.right: background.right
        anchors.bottom: background.bottom
        // Inset past the stadium end-caps so the bar never bleeds out the sides
        anchors.leftMargin: Math.max(background.height * 0.5, 18)
        anchors.rightMargin: Math.max(background.height * 0.5, 18)
        anchors.bottomMargin: 6
        z: 4
        active: islandRoot ? (islandRoot.isInstalling || islandRoot.isUninstalling) : false
        removing: islandRoot
            ? (islandRoot.isUninstalling
               || String((islandRoot.installData && islandRoot.installData.action) || "").indexOf("remov") >= 0
               || String((islandRoot.installData && islandRoot.installData.action) || "").indexOf("uninstall") >= 0)
            : false
    }

    // Modern typography with masculine hierarchy
    Item {
        id: textWrapper
        anchors.fill: parent
        opacity: 1.0
        z: 999

        // Smooth fade behavior
        Behavior on opacity {
            NumberAnimation { duration: 300; easing.type: Easing.OutCubic }
        }

        // Trigger fade manually when content changes
        Timer {
            id: fadeInTimer
            interval: 0
            repeat: false
            onTriggered: textWrapper.opacity = 1.0
        }

        Text {
            id: textDisplay
            textFormat: Text.PlainText
            text: islandRoot ? islandRoot.visibleDisplayText : ""
            elide: Text.ElideRight
            wrapMode: Text.NoWrap
            maximumLineCount: 1
            anchors.verticalCenter: parent.verticalCenter
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.leftMargin: (islandRoot && islandRoot.isMediaOnly)
                ? (islandRoot.padding + islandRoot.visualizerGutter)
                : (islandRoot ? islandRoot.padding : 20)
            anchors.rightMargin: islandRoot ? islandRoot.padding : 20

            font.family: islandRoot ? islandRoot.uiFont : (Kirigami.Theme.defaultFont.family || "sans-serif")
            font.pointSize: islandRoot ? islandRoot.pillFontSize : (Kirigami.Theme.defaultFont.pointSize + 0.5)
            font.weight: Font.Medium
            font.letterSpacing: 0.3
            color: islandRoot
                ? ModeColors.textColor(
                    islandRoot.isInstalling,
                    islandRoot.isUninstalling,
                    islandRoot.isInstalled,
                    islandRoot.isUninstalled,
                    islandRoot.isMediaOnly,
                    islandRoot.isDefaultState,
                    Kirigami.Theme.textColor,
                    background.followPanel
                )
                : Kirigami.Theme.textColor

            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
            renderType: Text.NativeRendering
            antialiasing: true
            clip: true

            onTextChanged: {
                textWrapper.opacity = 0.0
                fadeInTimer.start()
            }
        }
    }

    // Subtle breathing animation for active states
    SequentialAnimation {
        running: islandRoot ? (islandRoot.isInstalling || islandRoot.isUninstalling) : false
        loops: Animation.Infinite
        NumberAnimation {
            target: background
            property: "opacity"
            from: 0.95
            to: 1.0
            duration: 2500
            easing.type: Easing.InOutSine
        }
        NumberAnimation {
            target: background
            property: "opacity"
            from: 1.0
            to: 0.95
            duration: 2500
            easing.type: Easing.InOutSine
        }
    }

    // Smooth width transition (match root animatedWidth easing)
    Behavior on width {
        NumberAnimation { duration: 520; easing.type: Easing.InOutCubic }
    }

    Behavior on scale {
        NumberAnimation { duration: 200; easing.type: Easing.OutCubic }
    }
}
