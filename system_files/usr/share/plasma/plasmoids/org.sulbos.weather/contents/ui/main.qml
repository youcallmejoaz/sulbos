// SulbOS Weather (D-035): one city's weather today, as a desktop widget on the glass style.
// Data from Open-Meteo (open-meteo.com): free, no account, no key. Only the chosen city's
// coordinates are sent, and only while the widget is on the desktop. No other data leaves.
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC2
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.kirigami as Kirigami

PlasmoidItem {
    id: root

    readonly property bool hasCity: Plasmoid.configuration.city !== ""
    property bool choosing: !hasCity
    property bool loading: false
    property string error: ""
    property var current: null   // { temp, code, isDay }
    property var today: null     // { max, min }

    preferredRepresentation: fullRepresentation
    Plasmoid.backgroundHints: PlasmaCore.Types.StandardBackground
    toolTipMainText: hasCity ? Plasmoid.configuration.city : i18n("Weather")
    toolTipSubText: current ? i18n("%1, %2", tempText(current.temp), conditionText(current.code)) : ""

    Plasmoid.contextualActions: [
        PlasmaCore.Action {
            text: i18n("Change City…")
            icon.name: "find-location"
            onTriggered: root.choosing = true
        },
        PlasmaCore.Action {
            text: Plasmoid.configuration.fahrenheit ? i18n("Show in Celsius") : i18n("Show in Fahrenheit")
            icon.name: "temperature-normal"
            onTriggered: {
                Plasmoid.configuration.fahrenheit = !Plasmoid.configuration.fahrenheit;
                root.refresh();
            }
        }
    ]

    function tempText(t) {
        return Math.round(t) + "°";
    }

    // WMO weather codes, as Open-Meteo returns them.
    function conditionText(code) {
        if (code === 0) return i18n("Clear");
        if (code <= 2) return i18n("Partly Cloudy");
        if (code === 3) return i18n("Cloudy");
        if (code <= 48) return i18n("Fog");
        if (code <= 57) return i18n("Drizzle");
        if (code <= 67) return i18n("Rain");
        if (code <= 77) return i18n("Snow");
        if (code <= 82) return i18n("Showers");
        if (code <= 86) return i18n("Snow Showers");
        return i18n("Thunderstorms");
    }

    function conditionIcon(code, isDay) {
        const night = isDay ? "" : "-night";
        if (code === 0) return "weather-clear" + night;
        if (code <= 2) return "weather-few-clouds" + night;
        if (code === 3) return "weather-overcast";
        if (code <= 48) return "weather-fog";
        if (code <= 67 || (code >= 80 && code <= 82)) return "weather-showers";
        if (code <= 86) return "weather-snow";
        return "weather-storm";
    }

    function getJson(url, done) {
        const req = new XMLHttpRequest();
        req.onreadystatechange = function () {
            if (req.readyState !== XMLHttpRequest.DONE) return;
            if (req.status === 200) {
                try {
                    done(JSON.parse(req.responseText), "");
                } catch (e) {
                    done(null, i18n("The weather service sent something unexpected."));
                }
            } else {
                done(null, i18n("Can't reach the weather service."));
            }
        };
        req.open("GET", url);
        req.send();
    }

    function refresh() {
        if (!hasCity) return;
        loading = true;
        const c = Plasmoid.configuration;
        const url = "https://api.open-meteo.com/v1/forecast?latitude=" + c.latitude
            + "&longitude=" + c.longitude
            + "&current=temperature_2m,weather_code,is_day"
            + "&daily=temperature_2m_max,temperature_2m_min&forecast_days=1&timezone=auto"
            + (c.fahrenheit ? "&temperature_unit=fahrenheit" : "");
        getJson(url, function (data, err) {
            loading = false;
            error = err;
            if (!data) return;
            current = { temp: data.current.temperature_2m, code: data.current.weather_code, isDay: data.current.is_day === 1 };
            today = { max: data.daily.temperature_2m_max[0], min: data.daily.temperature_2m_min[0] };
        });
    }

    Component.onCompleted: refresh()

    Timer {
        interval: 30 * 60 * 1000
        running: root.hasCity && !root.choosing
        repeat: true
        onTriggered: root.refresh()
    }

    fullRepresentation: Item {
        Layout.preferredWidth: Kirigami.Units.gridUnit * 10
        Layout.preferredHeight: Kirigami.Units.gridUnit * 10
        Layout.minimumWidth: Kirigami.Units.gridUnit * 8
        Layout.minimumHeight: Kirigami.Units.gridUnit * 8

        // Today's weather
        ColumnLayout {
            anchors.fill: parent
            anchors.margins: Kirigami.Units.largeSpacing
            spacing: 0
            visible: !root.choosing

            QQC2.Label {
                Layout.fillWidth: true
                text: Plasmoid.configuration.city
                font.weight: Font.DemiBold
                elide: Text.ElideRight
            }
            QQC2.Label {
                text: root.current ? root.tempText(root.current.temp) : ""
                font.pointSize: Kirigami.Theme.defaultFont.pointSize * 3.2
                font.weight: Font.Light
            }
            Item { Layout.fillHeight: true }
            Kirigami.Icon {
                visible: root.current !== null
                source: root.current ? root.conditionIcon(root.current.code, root.current.isDay) : ""
                Layout.preferredWidth: Kirigami.Units.iconSizes.smallMedium
                Layout.preferredHeight: Kirigami.Units.iconSizes.smallMedium
            }
            QQC2.Label {
                Layout.fillWidth: true
                text: root.error !== "" ? root.error : (root.current ? root.conditionText(root.current.code) : (root.loading ? i18n("Loading…") : ""))
                font.weight: Font.DemiBold
                wrapMode: Text.WordWrap
            }
            QQC2.Label {
                visible: root.today !== null && root.error === ""
                text: root.today ? i18n("H:%1  L:%2", root.tempText(root.today.max), root.tempText(root.today.min)) : ""
                opacity: 0.8
            }
            QQC2.Button {
                visible: root.error !== ""
                text: i18n("Try Again")
                onClicked: root.refresh()
            }
        }

        // Choosing a city
        ColumnLayout {
            id: chooser
            anchors.fill: parent
            anchors.margins: Kirigami.Units.largeSpacing
            visible: root.choosing
            property var results: []
            property string note: i18n("Type your city to see its weather.")

            QQC2.Label {
                text: i18n("Weather")
                font.weight: Font.DemiBold
            }
            Kirigami.SearchField {
                id: search
                Layout.fillWidth: true
                placeholderText: i18n("City")
                onAccepted: {
                    const q = text.trim();
                    if (q.length < 2) return;
                    chooser.note = i18n("Searching…");
                    root.getJson("https://geocoding-api.open-meteo.com/v1/search?count=5&language=en&format=json&name="
                                 + encodeURIComponent(q), function (data, err) {
                        chooser.results = (data && data.results) ? data.results : [];
                        chooser.note = err !== "" ? err : (chooser.results.length === 0 ? i18n("No city found with that name.") : "");
                    });
                }
            }
            QQC2.Label {
                Layout.fillWidth: true
                visible: chooser.note !== ""
                text: chooser.note
                wrapMode: Text.WordWrap
                opacity: 0.8
            }
            ListView {
                Layout.fillWidth: true
                Layout.fillHeight: true
                clip: true
                model: chooser.results
                delegate: QQC2.ItemDelegate {
                    required property var modelData
                    width: ListView.view.width
                    text: modelData.name + (modelData.country ? ", " + modelData.country : "")
                    onClicked: {
                        Plasmoid.configuration.city = modelData.name;
                        Plasmoid.configuration.latitude = modelData.latitude;
                        Plasmoid.configuration.longitude = modelData.longitude;
                        chooser.results = [];
                        search.text = "";
                        root.choosing = false;
                        root.refresh();
                    }
                }
            }
            QQC2.Button {
                visible: root.hasCity
                text: i18n("Cancel")
                onClicked: root.choosing = false
            }
        }
    }
}
