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
        return tasks.data(idx, TaskManager.AbstractTasksModel.AppName) || "";
    }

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
