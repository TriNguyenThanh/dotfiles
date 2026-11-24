pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import org.kde.plasma.workspace.calendar as PlasmaCalendar

ColumnLayout {
    id: root
    property var enabledPlugins: []
    signal pluginsEdited(var plugins)
    PlasmaCalendar.EventPluginsManager {
        id: manager
        enabledPlugins: root.enabledPlugins
    }
    Repeater {
        model: manager.model
        delegate: CheckBox {
            required property var model
            text: model.display
            checked: root.enabledPlugins.indexOf(model.pluginId) >= 0
            onToggled: {
                var plugins = root.enabledPlugins.slice();
                var index = plugins.indexOf(model.pluginId);
                if (checked && index < 0)
                    plugins.push(model.pluginId);
                else if (!checked && index >= 0)
                    plugins.splice(index, 1);
                root.pluginsEdited(plugins);
            }
        }
    }
}
