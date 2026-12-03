import QtQuick

Item {
    id: root
    property string currentPage: "dashboard"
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
}
