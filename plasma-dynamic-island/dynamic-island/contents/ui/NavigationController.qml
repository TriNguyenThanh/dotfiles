import QtQuick

Item {
    id: root
    property string currentPage: "dashboard"
    property bool blocked: false
    readonly property var pages: [
        {
            key: "dashboard",
            label: "Dashboard"
        },
        {
            key: "system",
            label: "System"
        },
        {
            key: "media",
            label: "Media"
        },
        {
            key: "volume",
            label: "Volume"
        },
        {
            key: "power",
            label: "Power & Display"
        },
        {
            key: "calendar",
            label: "Calendar"
        },
        {
            key: "files",
            label: "Files"
        },
        {
            key: "llm",
            label: "Local LLM"
        },
        {
            key: "install",
            label: "Packages"
        }
    ]
    readonly property int currentIndex: {
        for (var i = 0; i < pages.length; ++i)
            if (pages[i].key === currentPage)
                return i;
        return 0;
    }
    property real wheelRemainder: 0
    property bool pixelScrolling: false

    function resetWheel() {
        wheelRemainder = 0;
    }

    function step(direction) {
        if (blocked || !direction)
            return;
        resetWheel();
        var index = (currentIndex + (direction > 0 ? 1 : -1) + pages.length) % pages.length;
        currentPage = pages[index].key;
    }

    function scroll(angleDeltaY, pixelDeltaY, inverted) {
        if (blocked) {
            resetWheel();
            return;
        }
        var pixels = pixelDeltaY !== 0;
        var delta = pixels ? pixelDeltaY : angleDeltaY;
        if (!delta)
            return;
        if (inverted)
            delta = -delta;
        if (pixelScrolling !== pixels || wheelRemainder * delta < 0)
            resetWheel();
        pixelScrolling = pixels;
        wheelRemainder += delta;
        wheelIdleTimer.restart();
        var threshold = pixels ? 40 : 120;
        if (Math.abs(wheelRemainder) >= threshold) {
            var remaining = wheelRemainder % threshold;
            step(wheelRemainder > 0 ? -1 : 1);
            wheelRemainder = remaining;
        }
    }

    onBlockedChanged: resetWheel()
    onCurrentPageChanged: resetWheel()
    Timer {
        id: wheelIdleTimer
        interval: 250
        onTriggered: root.resetWheel()
    }
}
