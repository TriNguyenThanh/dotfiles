pragma ComponentBehavior: Bound
import QtQuick 2.15
import QtQuick.Controls 2.15 as Controls
import org.kde.kirigami as Kirigami
import "../code/shelf.js" as Shelf

Item {
    id: root
    property var islandRoot
    readonly property var urls: islandRoot ? Shelf.add([], islandRoot.shelfUrls) : []
    property string feedback: ""
    property bool dragging: false
    width: parent ? parent.width : 400
    implicitHeight: content.implicitHeight + 24
    height: implicitHeight

    function holdInteraction(held) {
        if (islandRoot && typeof islandRoot.interactionHeld !== "undefined")
            islandRoot.interactionHeld = held;
    }

    Component.onDestruction: {
        if (dragging)
            holdInteraction(false);
    }

    function openFile(url) {
        var safe = Shelf.normalize(url);
        if (!safe || !Qt.openUrlExternally(safe))
            feedback = qsTr("Could not open this file. It may have moved or been deleted.");
    }

    readonly property bool followPanel: !islandRoot || islandRoot.followPanelTheme !== false
    readonly property color primaryText: followPanel ? Kirigami.Theme.textColor : "#ffffff"
    readonly property color mutedText: followPanel ? Qt.rgba(Kirigami.Theme.textColor.r, Kirigami.Theme.textColor.g, Kirigami.Theme.textColor.b, 0.72) : "#c3c3ce"

    Rectangle {
        anchors.fill: parent
        radius: 14
        color: drop.containsDrag
            ? "#263d42"
            : (root.followPanel
                ? Qt.rgba(Kirigami.Theme.textColor.r, Kirigami.Theme.textColor.g, Kirigami.Theme.textColor.b, 0.09)
                : "#242429")
        border.width: 0
    }

    Column {
        id: content
        x: 12
        y: 12
        width: parent.width - 24
        spacing: 8
        Row {
            width: parent.width
            spacing: 8
            Text {
                width: parent.width - clearButton.width - 8
                anchors.verticalCenter: parent.verticalCenter
                text: qsTr("File shelf") + (root.urls.length ? " · " + root.urls.length + "/20" : "")
                color: root.primaryText
                font.pointSize: Kirigami.Theme.defaultFont.pointSize
                font.weight: Font.DemiBold
            }
            Controls.Button {
                id: clearButton
                objectName: "shelfClear"
                text: qsTr("Clear")
                enabled: root.urls.length > 0
                Accessible.name: qsTr("Remove all files from shelf")
                onClicked: {
                    if (root.islandRoot)
                        root.islandRoot.clearShelf();
                    root.feedback = "";
                }
            }
        }
        Text {
            width: parent.width
            text: drop.containsDrag ? qsTr("Drop local files here") : root.urls.length ? qsTr("Open a file or drag it to another app. Originals stay in place.") : qsTr("Drop local files here to keep them handy. Originals stay in place.")
            color: root.mutedText
            font.pointSize: Kirigami.Theme.defaultFont.pointSize
            wrapMode: Text.WordWrap
        }
        Flickable {
            id: fileViewport
            function reveal(item) {
                var top = item.mapToItem(fileList, 0, 0).y;
                if (top < contentY)
                    contentY = top;
                else if (top + item.height > contentY + height)
                    contentY = top + item.height - height;
            }
            width: parent.width
            height: Math.min(fileList.implicitHeight, 192)
            contentWidth: width
            contentHeight: fileList.implicitHeight
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            Controls.ScrollBar.vertical: Controls.ScrollBar {}
            Column {
                id: fileList
                width: parent.width
                spacing: 6
                Repeater {
                    model: root.urls
                    delegate: Row {
                        id: fileRow
                        required property string modelData
                        width: content.width
                        spacing: 6
                        Rectangle {
                            id: fileControl
                            width: parent.width - removeButton.width - 6
                            height: Math.max(36, removeButton.height)
                            radius: 7
                            color: root.followPanel
                                ? Qt.rgba(Kirigami.Theme.textColor.r, Kirigami.Theme.textColor.g, Kirigami.Theme.textColor.b, (fileMouse.containsMouse || activeFocus) ? 0.18 : 0.10)
                                : ((fileMouse.containsMouse || activeFocus) ? "#41414c" : "#303038")
                            border.width: 0
                            activeFocusOnTab: true
                            onActiveFocusChanged: if (activeFocus)
                                fileViewport.reveal(fileControl)
                            Accessible.role: Accessible.Button
                            Accessible.name: qsTr("Open %1").arg(Shelf.name(fileRow.modelData))
                            Accessible.description: qsTr("Drag to copy this file to another app")
                            Accessible.onPressAction: root.openFile(fileRow.modelData)
                            Keys.onReturnPressed: root.openFile(fileRow.modelData)
                            Keys.onEnterPressed: root.openFile(fileRow.modelData)
                            Keys.onSpacePressed: root.openFile(fileRow.modelData)
                            Kirigami.Icon {
                                x: 8
                                anchors.verticalCenter: parent.verticalCenter
                                width: 20
                                height: 20
                                source: "text-x-generic"
                            }
                            Text {
                                x: 36
                                width: parent.width - 44
                                anchors.verticalCenter: parent.verticalCenter
                                text: Shelf.name(fileRow.modelData)
                                textFormat: Text.PlainText
                                color: root.primaryText
                                font.pointSize: Kirigami.Theme.defaultFont.pointSize
                                elide: Text.ElideMiddle
                            }
                            Item {
                                id: dragProxy
                                Drag.active: fileMouse.drag.active
                                Drag.dragType: Drag.Automatic
                                Drag.supportedActions: Qt.CopyAction
                                Drag.proposedAction: Qt.CopyAction
                                Drag.mimeData: ({
                                        "text/uri-list": fileRow.modelData + "\r\n"
                                    })
                                Drag.onDragStarted: {
                                    root.dragging = true;
                                    root.holdInteraction(true);
                                    if (root.islandRoot)
                                        root.islandRoot.cancelCollapse();
                                }
                                Drag.onDragFinished: {
                                    root.dragging = false;
                                    root.holdInteraction(false);
                                    x = 0;
                                    y = 0;
                                    if (root.islandRoot)
                                        root.islandRoot.scheduleCollapse();
                                }
                            }
                            MouseArea {
                                id: fileMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                drag.target: dragProxy
                                onPressed: {
                                    fileControl.forceActiveFocus();
                                    if (root.islandRoot)
                                        root.islandRoot.cancelCollapse();
                                }
                                onClicked: root.openFile(fileRow.modelData)
                            }
                            Controls.ToolTip {
                                id: filenameTip
                                visible: fileMouse.containsMouse
                                delay: 700
                                text: decodeURIComponent(fileRow.modelData.substring(7))
                                contentItem: Text {
                                    text: filenameTip.text
                                    textFormat: Text.PlainText
                                    color: filenameTip.palette.toolTipText
                                }
                            }
                        }
                        Controls.Button {
                            id: removeButton
                            objectName: "shelfRemove"
                            text: "×"
                            onActiveFocusChanged: if (activeFocus)
                                fileViewport.reveal(removeButton)
                            Accessible.name: qsTr("Remove %1 from shelf").arg(Shelf.name(fileRow.modelData))
                            onClicked: {
                                if (root.islandRoot)
                                    root.islandRoot.removeShelfUrl(fileRow.modelData);
                                root.feedback = "";
                            }
                        }
                    }
                }
            }
        }
        Text {
            width: parent.width
            visible: root.feedback.length > 0
            text: root.feedback
            textFormat: Text.PlainText
            color: "#ffd097"
            font.pointSize: Kirigami.Theme.defaultFont.pointSize
            wrapMode: Text.WordWrap
            Accessible.role: Accessible.AlertMessage
            Accessible.name: text
        }
    }

    DropArea {
        id: drop
        anchors.fill: parent
        onEntered: function (drag) {
            if (root.islandRoot)
                root.islandRoot.cancelCollapse();
            drag.accepted = drag.hasUrls;
            if (!drag.hasUrls)
                root.feedback = qsTr("Only local files can be added.");
        }
        onExited: if (root.islandRoot && !root.dragging)
            root.islandRoot.scheduleCollapse()
        onDropped: function (event) {
            var accepted = [];
            var rejected = false;
            for (var i = 0; i < event.urls.length; ++i) {
                var url = Shelf.normalize(String(event.urls[i]));
                if (url)
                    accepted.push(url);
                else
                    rejected = true;
            }
            var total = Shelf.add([], root.urls).length;
            var unique = Shelf.add([], accepted);
            var additions = 0;
            for (var j = 0; j < unique.length; ++j)
                if (root.urls.indexOf(unique[j]) < 0)
                    additions++;
            if (accepted.length && root.islandRoot) {
                root.islandRoot.addShelfUrls(accepted);
                event.accept(Qt.CopyAction);
            } else
                event.accepted = false;
            root.feedback = rejected ? qsTr("Only local files were added; other links are unsupported.") : "";
            if (total + additions > 20 || accepted.length > 20)
                root.feedback = qsTr("The shelf holds up to 20 files. Remove some to add more.");
            if (!accepted.length)
                root.feedback = qsTr("Only local files can be added.");
            if (root.islandRoot)
                root.islandRoot.scheduleCollapse();
        }
    }
    HoverHandler {
        onHoveredChanged: {
            if (!root.islandRoot)
                return;
            if (hovered)
                root.islandRoot.cancelCollapse();
            else if (!root.dragging)
                root.islandRoot.scheduleCollapse();
        }
    }
}
