// SulbOS Calendar (D-035): this month at a glance, like the small macOS calendar widget.
// The month name in the accent red, one row of weekday letters, and today in a red circle.
// Follows the user's locale for the first day of the week. Reads nothing, sends nothing.
import QtQuick
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.components as PlasmaComponents3
import org.kde.kirigami as Kirigami

PlasmoidItem {
    id: root

    property date now: new Date()
    readonly property color red: "#FF3B30"
    readonly property int firstDay: Qt.locale().firstDayOfWeek % 7      // 0 = Sunday
    readonly property int year: now.getFullYear()
    readonly property int month: now.getMonth()
    readonly property int lead: (new Date(year, month, 1).getDay() - firstDay + 7) % 7
    readonly property int days: new Date(year, month + 1, 0).getDate()

    preferredRepresentation: fullRepresentation
    Plasmoid.backgroundHints: PlasmaCore.Types.StandardBackground
    toolTipMainText: Qt.formatDate(now, Qt.locale(), Locale.LongFormat)

    // Midnight and month changes: check once a minute.
    Timer {
        interval: 60000
        running: true
        repeat: true
        onTriggered: {
            const d = new Date();
            if (d.getDate() !== root.now.getDate()) {
                root.now = d;
            }
        }
    }

    fullRepresentation: ColumnLayout {
        Layout.preferredWidth: Kirigami.Units.gridUnit * 9
        Layout.preferredHeight: Kirigami.Units.gridUnit * 9
        spacing: Kirigami.Units.smallSpacing

        PlasmaComponents3.Label {
            text: Qt.locale().standaloneMonthName(root.month, Locale.LongFormat).toUpperCase()
            textFormat: Text.PlainText
            color: root.red
            font.weight: Font.Bold
            font.pointSize: Kirigami.Theme.smallFont.pointSize
            Layout.leftMargin: Kirigami.Units.smallSpacing
        }

        GridLayout {
            columns: 7
            rowSpacing: 0
            columnSpacing: 0
            Layout.fillWidth: true
            Layout.fillHeight: true

            // Weekday letters
            Repeater {
                model: 7
                PlasmaComponents3.Label {
                    required property int index
                    text: Qt.locale().standaloneDayName((root.firstDay + index) % 7, Locale.NarrowFormat)
                    textFormat: Text.PlainText
                    font.pointSize: Kirigami.Theme.smallFont.pointSize
                    font.weight: Font.DemiBold
                    opacity: 0.55
                    horizontalAlignment: Text.AlignHCenter
                    Layout.fillWidth: true
                    Layout.preferredWidth: 1
                }
            }

            // Days: blank cells before the 1st, then the month
            Repeater {
                model: root.lead + root.days
                Item {
                    required property int index
                    readonly property int day: index - root.lead + 1
                    readonly property bool isToday: day === root.now.getDate()
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    Layout.preferredWidth: 1
                    Layout.preferredHeight: 1

                    Rectangle {
                        visible: parent.isToday && parent.day > 0
                        anchors.centerIn: parent
                        width: Math.min(parent.width, parent.height) - 2
                        height: width
                        radius: width / 2
                        color: root.red
                    }
                    PlasmaComponents3.Label {
                        anchors.centerIn: parent
                        visible: parent.day > 0
                        text: parent.day
                        textFormat: Text.PlainText
                        font.pointSize: Kirigami.Theme.smallFont.pointSize
                        font.weight: parent.isToday ? Font.Bold : Font.Medium
                        color: parent.isToday ? "white" : Kirigami.Theme.textColor
                    }
                }
            }
        }
    }
}
