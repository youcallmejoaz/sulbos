// SulbOS Dock (spec 7.3, D-032). Pinned apps and open apps in one row, a small dot
// under every open app, a bounce while an app starts, the app's name on hover, and
// Open / Keep in Dock / Quit on right-click. Built on Plasma's own task model, the
// same one the stock task manager uses, so windows, launching and pinning behave
// the same; only the drawing is ours (the stock one can only draw a bar).
import QtQuick
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.extras as PlasmaExtras
import org.kde.kirigami as Kirigami
import org.kde.taskmanager as TaskManager

PlasmoidItem {
    id: root

    // The names SulbOS uses for its core apps (the menu bar's app name uses the same ones).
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

    preferredRepresentation: fullRepresentation
    Plasmoid.backgroundHints: "NoBackground"
    Plasmoid.constraintHints: Plasmoid.CanFillArea

    readonly property int iconSize: Math.max(24, Math.min(height, 64) - Kirigami.Units.smallSpacing * 4)
    readonly property int cell: iconSize + Kirigami.Units.smallSpacing * 2

    TaskManager.TasksModel {
        id: tasks
        screenGeometry: Plasmoid.containment.screenGeometry
        filterByCurrentVirtualDesktop: false
        filterByScreen: false
        filterByActivity: false
        sortMode: TaskManager.TasksModel.SortManual
        groupMode: TaskManager.TasksModel.GroupApplications
        groupInline: false
        separateLaunchers: false
        launchInPlace: true
        hideActivatedLaunchers: true
        launcherList: Plasmoid.configuration.launchers
        onLauncherListChanged: Plasmoid.configuration.launchers = launcherList
    }

    fullRepresentation: Item {
        Layout.preferredWidth: tasks.count * root.cell
        Layout.minimumWidth: tasks.count * root.cell
        Layout.fillHeight: true

        Row {
            anchors.centerIn: parent
            spacing: 0

            Repeater {
                model: tasks

                delegate: Item {
                    id: tile
                    required property var model
                    required property int index
                    readonly property bool running: !model.IsLauncher || model.IsStartup === true
                    width: root.cell
                    height: root.height

                    function modelIndex() { return tasks.makeModelIndex(index); }

                    Kirigami.Icon {
                        id: icon
                        width: root.iconSize
                        height: root.iconSize
                        anchors.horizontalCenter: parent.horizontalCenter
                        y: (parent.height - height) / 2 - Kirigami.Units.smallSpacing / 2
                        source: tile.model.decoration
                        active: mouse.containsMouse
                        scale: mouse.pressed ? 0.92 : 1.0
                        Behavior on scale { NumberAnimation { duration: 120; easing.type: Easing.OutCubic } }

                        // Launch bounce while the app starts, like macOS.
                        SequentialAnimation on y {
                            running: tile.model.IsStartup === true
                            loops: Animation.Infinite
                            alwaysRunToEnd: true
                            NumberAnimation { to: (tile.height - root.iconSize) / 2 - root.iconSize * 0.35; duration: 260; easing.type: Easing.OutQuad }
                            NumberAnimation { to: (tile.height - root.iconSize) / 2 - Kirigami.Units.smallSpacing / 2; duration: 260; easing.type: Easing.InQuad }
                        }
                    }

                    // The dot under an open app.
                    Rectangle {
                        visible: tile.running
                        width: 4
                        height: 4
                        radius: 2
                        anchors.horizontalCenter: parent.horizontalCenter
                        anchors.bottom: parent.bottom
                        anchors.bottomMargin: 2
                        color: Kirigami.Theme.textColor
                        opacity: 0.75
                    }

                    PlasmaCore.ToolTipArea {
                        anchors.fill: parent
                        mainText: root.names[String(tile.model.AppId || "").replace(/\.desktop$/, "")] || tile.model.AppName || tile.model.display || ""
                        location: Plasmoid.location
                    }

                    MouseArea {
                        id: mouse
                        anchors.fill: parent
                        hoverEnabled: true
                        acceptedButtons: Qt.LeftButton | Qt.RightButton
                        onClicked: mouseEvent => {
                            if (mouseEvent.button === Qt.RightButton) {
                                menu.target = tile;
                                menu.visualParent = tile;
                                menu.build();
                                menu.openRelative();
                            } else {
                                tasks.requestActivate(tile.modelIndex());
                            }
                        }
                    }
                }
            }
        }
    }

    PlasmaExtras.Menu {
        id: menu
        property var target: null
        placement: PlasmaExtras.Menu.TopPosedLeftAlignedPopup

        function add(text, action) {
            const it = itemComponent.createObject(menu, { text: text });
            it.clicked.connect(action);
            menu.addMenuItem(it);
        }

        function build() {
            menu.clearMenuItems();
            const t = menu.target;
            if (!t) {
                return;
            }
            const idx = t.modelIndex();
            const url = t.model.LauncherUrlWithoutIcon;
            menu.add(t.running ? i18n("New Window") : i18n("Open"), () => tasks.requestNewInstance(idx));
            if (url && tasks.launcherPosition(url) >= 0) {
                menu.add(i18n("Remove from Dock"), () => tasks.requestRemoveLauncher(url));
            } else if (url) {
                menu.add(i18n("Keep in Dock"), () => tasks.requestAddLauncher(url));
            }
            if (t.running && !t.model.IsLauncher) {
                menu.add(i18n("Quit"), () => tasks.requestClose(idx));
            }
        }
    }

    Component {
        id: itemComponent
        PlasmaExtras.MenuItem {}
    }
}
