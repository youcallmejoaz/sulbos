// SulbOS Software Update (spec 6.3 and 7.9). Plain words, one clear action at a time.
import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import org.kde.kcmutils as KCMUtils

KCMUtils.SimpleKCM {
    id: root

    readonly property var status: kcm.status
    readonly property var check: kcm.check
    readonly property var download: kcm.download
    readonly property string currentVersion: status.booted ? (status.booted.version || "") : ""
    readonly property bool onBeta: status.booted ? String(status.booted.ref || "").endsWith(":testing") : false
    readonly property bool metered: status.metered === true
    readonly property var staged: status.staged || null
    readonly property var previous: status.rollback || null
    readonly property bool updateAvailable: check.ok === true && check.available === true
    readonly property bool downloaded: staged !== null && download.ok === true && download.digest === staged.digest
    readonly property bool pendingAtRestart: (staged !== null && staged.downloadOnly === false) || status.rollbackQueued === true
    readonly property string newVersion: matchDetail(/Version:\s*(\S+)/)
    readonly property string downloadSize: matchDetail(/Added layers:.*Size:\s*([0-9.]+\s*\S+)/)
    readonly property string whatsNew: String(check.whatsNew || "")

    function matchDetail(re) {
        const m = String(check.details || "").match(re);
        return m ? m[1] : "";
    }

    ColumnLayout {
        anchors.horizontalCenter: parent.horizontalCenter
        width: Math.min(parent.width, Kirigami.Units.gridUnit * 34)
        spacing: Kirigami.Units.largeSpacing * 2

        // Header: what is installed now.
        RowLayout {
            Layout.fillWidth: true
            spacing: Kirigami.Units.largeSpacing * 2
            Kirigami.Icon {
                source: "system-software-update"
                implicitWidth: Kirigami.Units.iconSizes.enormous
                implicitHeight: implicitWidth
            }
            ColumnLayout {
                spacing: Kirigami.Units.smallSpacing
                // The window title already says Software Update; name the system, like macOS.
                Kirigami.Heading {
                    level: 1
                    text: i18n("SulbOS")
                }
                QQC2.Label {
                    text: root.currentVersion !== "" ? i18n("Version %1", root.currentVersion) : ""
                    visible: text !== ""
                    opacity: 0.8
                }
            }
        }

        // Status card: one message, one main action.
        Kirigami.AbstractCard {
            Layout.fillWidth: true
            contentItem: ColumnLayout {
                spacing: Kirigami.Units.largeSpacing

                RowLayout {
                    spacing: Kirigami.Units.largeSpacing
                    QQC2.BusyIndicator {
                        running: kcm.busy
                        visible: kcm.busy
                        implicitWidth: Kirigami.Units.iconSizes.medium
                        implicitHeight: implicitWidth
                    }
                    Kirigami.Icon {
                        visible: !kcm.busy
                        source: root.updateAvailable || root.pendingAtRestart ? "update-high" : "checkmark"
                        implicitWidth: Kirigami.Units.iconSizes.medium
                        implicitHeight: implicitWidth
                    }
                    QQC2.Label {
                        Layout.fillWidth: true
                        wrapMode: Text.Wrap
                        font.bold: true
                        text: {
                            if (kcm.busy) {
                                switch (kcm.runningVerb) {
                                case "check": return i18n("Checking for updates…");
                                case "download": return i18n("Downloading the update…");
                                case "rollback": return i18n("Preparing the previous version…");
                                case "apply-at-restart": return i18n("Getting the update ready for your next restart…");
                                case "apply-now": return i18n("Installing. Your PC will restart…");
                                case "channel-stable":
                                case "channel-testing": return i18n("Changing update channel…");
                                default: return i18n("Reading the current version…");
                                }
                            }
                            if (status.rollbackQueued === true) {
                                return i18n("The previous version will start when you restart.");
                            }
                            if (root.pendingAtRestart) {
                                return i18n("The update will be installed when you restart.");
                            }
                            if (root.downloaded) {
                                return i18n("SulbOS %1 is ready to install.", root.newVersion || i18n("update"));
                            }
                            if (root.updateAvailable) {
                                return root.newVersion !== ""
                                    ? i18n("SulbOS %1 is available.", root.newVersion)
                                    : i18n("An update is available.");
                            }
                            if (check.ok === true) {
                                return i18n("Your PC is up to date.");
                            }
                            return i18n("Check for updates to see if a new version is available.");
                        }
                    }
                }

                QQC2.Label {
                    Layout.fillWidth: true
                    wrapMode: Text.Wrap
                    visible: root.updateAvailable && !root.downloaded && !kcm.busy
                    opacity: 0.8
                    text: {
                        let t = root.downloadSize !== "" ? i18n("Download size: up to %1.", root.downloadSize) : "";
                        if (root.metered) {
                            t += (t ? " " : "") + i18n("You are on a metered connection, so this may use paid data.");
                        }
                        return t;
                    }
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: Kirigami.Units.smallSpacing
                    visible: (root.updateAvailable || root.downloaded) && root.whatsNew !== ""

                    Kirigami.Heading {
                        level: 4
                        text: i18n("What's New")
                    }
                    Repeater {
                        model: root.whatsNew.split("\n").filter(l => l.trim() !== "")
                        delegate: QQC2.Label {
                            required property string modelData
                            Layout.fillWidth: true
                            wrapMode: Text.Wrap
                            text: "• " + modelData
                        }
                    }
                }

                QQC2.Label {
                    Layout.fillWidth: true
                    wrapMode: Text.Wrap
                    visible: kcm.lastError !== ""
                    color: Kirigami.Theme.negativeTextColor
                    text: kcm.lastError
                }

                RowLayout {
                    Layout.alignment: Qt.AlignRight
                    spacing: Kirigami.Units.largeSpacing

                    QQC2.Button {
                        visible: !root.updateAvailable && !root.downloaded && !root.pendingAtRestart
                        enabled: !kcm.busy
                        text: i18n("Check Now")
                        onClicked: kcm.run("check")
                    }
                    QQC2.Button {
                        visible: root.updateAvailable && !root.downloaded && !root.pendingAtRestart
                        enabled: !kcm.busy
                        highlighted: true
                        text: root.metered ? i18n("Download Anyway") : i18n("Update Now")
                        onClicked: kcm.run("download")
                    }
                    QQC2.Button {
                        visible: root.downloaded && !root.pendingAtRestart
                        enabled: !kcm.busy
                        text: i18n("Install at Next Restart")
                        onClicked: kcm.run("apply-at-restart")
                    }
                    QQC2.Button {
                        visible: root.downloaded && !root.pendingAtRestart
                        enabled: !kcm.busy
                        highlighted: true
                        text: i18n("Restart Now")
                        onClicked: kcm.run("apply-now")
                    }
                    QQC2.Button {
                        visible: root.pendingAtRestart
                        enabled: !kcm.busy
                        highlighted: true
                        text: i18n("Restart Now")
                        onClicked: kcm.restart()
                    }
                }
            }
        }

        // Undo: always one click away.
        Kirigami.AbstractCard {
            Layout.fillWidth: true
            visible: root.previous !== null
            contentItem: RowLayout {
                spacing: Kirigami.Units.largeSpacing
                ColumnLayout {
                    Layout.fillWidth: true
                    QQC2.Label {
                        text: i18n("Restore Previous Version")
                        font.bold: true
                    }
                    QQC2.Label {
                        Layout.fillWidth: true
                        wrapMode: Text.Wrap
                        opacity: 0.8
                        text: root.previous ? i18n("Go back to SulbOS %1. Your files and settings stay as they are.", root.previous.version) : ""
                    }
                }
                QQC2.Button {
                    enabled: !kcm.busy
                    text: i18n("Restore…")
                    onClicked: restoreDialog.open()
                }
            }
        }

        // Beta updates, off by default (spec 6.3).
        Kirigami.AbstractCard {
            Layout.fillWidth: true
            contentItem: RowLayout {
                spacing: Kirigami.Units.largeSpacing
                ColumnLayout {
                    Layout.fillWidth: true
                    QQC2.Label {
                        text: i18n("Beta Updates")
                        font.bold: true
                    }
                    QQC2.Label {
                        Layout.fillWidth: true
                        wrapMode: Text.Wrap
                        opacity: 0.8
                        text: i18n("Get new versions as soon as they pass testing, before they are released to everyone.")
                    }
                }
                QQC2.Switch {
                    checked: root.onBeta
                    enabled: !kcm.busy
                    onToggled: kcm.run(checked ? "channel-testing" : "channel-stable")
                }
            }
        }
    }

    Kirigami.PromptDialog {
        id: restoreDialog
        title: i18n("Restore the previous version?")
        subtitle: root.previous
            ? i18n("Your PC will start SulbOS %1 after the next restart. Your files and settings are not changed. You can update again later.", root.previous.version)
            : ""
        standardButtons: Kirigami.Dialog.NoButton
        customFooterActions: [
            Kirigami.Action {
                text: i18n("Restore")
                onTriggered: {
                    kcm.run("rollback");
                    restoreDialog.close();
                }
            },
            Kirigami.Action {
                text: i18n("Cancel")
                onTriggered: restoreDialog.close()
            }
        ]
    }
}
