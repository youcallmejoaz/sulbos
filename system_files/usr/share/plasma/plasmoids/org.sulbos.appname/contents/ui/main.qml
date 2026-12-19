// The active app's name in bold, between the SulbOS menu and the app's own menus (spec 7.2).
// Shows "Files" style names from the app's .desktop file, and nothing on the bare desktop.
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC2
import org.kde.plasma.plasmoid
import org.kde.kirigami as Kirigami
import org.kde.taskmanager as TaskManager

PlasmoidItem {
    id: root

    preferredRepresentation: fullRepresentation
    Plasmoid.backgroundHints: "NoBackground"

    TaskManager.TasksModel {
        id: tasks
        // No filters: only the active window matters here.
        filterByCurrentVirtualDesktop: false
        filterByScreen: false
        filterByActivity: false
        groupMode: TaskManager.TasksModel.GroupDisabled
    }

    readonly property string appName: {
        const idx = tasks.activeTask;
        if (!idx || !idx.valid) {
            return "";
        }
        const id = String(tasks.data(idx, TaskManager.AbstractTasksModel.AppId) || "").replace(/\.desktop$/, "");
        return root.names[id] || tasks.data(idx, TaskManager.AbstractTasksModel.AppName) || "";
    }

    // The names SulbOS uses for its core apps (the Dock and menus use the same ones).
    readonly property var names: ({
        "org.kde.dolphin": i18n("Files"),
        "systemsettings": i18n("Settings"),
        "org.kde.systemsettings": i18n("Settings"),
        "org.kde.discover": i18n("Store"),
        "kcm_sulbos_update": i18n("Software Update"),
        "org.kde.konsole": i18n("Terminal"),
        "org.kde.kinfocenter": i18n("About This PC"),
        "brave-browser": i18n("Brave")
    })

    fullRepresentation: QQC2.Label {
        text: root.appName
        font.weight: Font.Bold
        elide: Text.ElideRight
        verticalAlignment: Text.AlignVCenter
        Layout.preferredWidth: Math.min(implicitWidth, Kirigami.Units.gridUnit * 12)
        Layout.minimumWidth: root.appName === "" ? 0 : implicitWidth
        Layout.fillHeight: true
        leftPadding: Kirigami.Units.smallSpacing
        rightPadding: Kirigami.Units.smallSpacing
    }
}
