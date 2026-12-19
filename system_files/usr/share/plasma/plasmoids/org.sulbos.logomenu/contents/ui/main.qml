// SulbOS menu (spec 7.2): the logo at the left of the menu bar opens a short menu,
// like the macOS Apple menu. Every entry uses a stock Plasma or systemd action.
import QtQuick
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.plasma5support as P5Support
import org.kde.kirigami as Kirigami
import org.kde.plasma.extras as PlasmaExtras

PlasmoidItem {
    id: root

    preferredRepresentation: compactRepresentation
    Plasmoid.icon: "start-here-symbolic"
    toolTipMainText: i18n("SulbOS")

    P5Support.DataSource {
        id: runner
        engine: "executable"
        connectedSources: []
        onNewData: (source, data) => disconnectSource(source)
        function run(cmd) { connectSource(cmd) }
    }

    readonly property string logout: "dbus-send --session --type=method_call --dest=org.kde.LogoutPrompt /LogoutPrompt org.kde.LogoutPrompt."

    // Labels live here so they can be renamed in one place (spec 7.9).
    readonly property var entries: [
        { label: i18n("About This PC"), cmd: "kinfocenter" },
        { separator: true },
        { label: i18n("System Settings…"), cmd: "systemsettings" },
        { label: i18n("Store…"), cmd: "plasma-discover" },
        { separator: true },
        { label: i18n("Force Quit…"), cmd: "dbus-send --session --type=method_call --dest=org.kde.KWin /KWin org.kde.KWin.killWindow" },
        { separator: true },
        { label: i18n("Sleep"), cmd: "systemctl suspend" },
        { label: i18n("Restart…"), cmd: root.logout + "promptReboot" },
        { label: i18n("Shut Down…"), cmd: root.logout + "promptShutDown" },
        { separator: true },
        { label: i18n("Lock Screen"), cmd: "loginctl lock-session" },
        { label: i18n("Log Out…"), cmd: root.logout + "promptLogout" }
    ]

    PlasmaExtras.Menu {
        id: menu
        visualParent: root.compactRepresentationItem
        placement: PlasmaExtras.Menu.BottomPosedLeftAlignedPopup
    }

    Component {
        id: itemComponent
        PlasmaExtras.MenuItem {}
    }

    function openMenu() {
        menu.clearMenuItems();
        for (const e of entries) {
            const it = itemComponent.createObject(menu);
            if (e.separator) {
                it.separator = true;
            } else {
                it.text = e.label;
                const cmd = e.cmd;
                it.clicked.connect(() => runner.run(cmd));
            }
            menu.addMenuItem(it);
        }
        menu.openRelative();
    }

    // The logo ships inside the applet and is tinted with the text colour, so it shows in light
    // and dark whatever icon theme is active (the theme lookup left the menu bar blank in CI).
    compactRepresentation: Kirigami.Icon {
        source: Qt.resolvedUrl("../images/logo.svg")
        isMask: true
        color: Kirigami.Theme.textColor
        active: mouse.containsMouse
        Layout.preferredWidth: Kirigami.Units.iconSizes.small + Kirigami.Units.smallSpacing * 2
        MouseArea {
            id: mouse
            anchors.fill: parent
            hoverEnabled: true
            onClicked: root.openMenu()
        }
    }
}
