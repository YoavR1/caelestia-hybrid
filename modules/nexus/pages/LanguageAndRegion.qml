import QtQuick
import QtQuick.Layouts
import Caelestia.Config
import qs.components
import qs.components.controls
import qs.services
import qs.modules.nexus.common

PageBase {
    id: root

    // Temperature units (index 0 = Celsius, 1 = Fahrenheit — matches Weather.formatTemp)
    readonly property list<MenuItem> tempItems: [
        MenuItem {
            text: "°C"
        },
        MenuItem {
            text: "°F"
        }
    ]

    // Clock format (index 0 = 24-hour, 1 = 12-hour — matches Time.useTwelveHourClock)
    readonly property list<MenuItem> clockItems: [
        MenuItem {
            text: qsTr("24-hour")
        },
        MenuItem {
            text: qsTr("12-hour")
        }
    ]

    property var searchResults: []
    property bool searching: false
    property bool searchAttempted: false
    property string searchError: ""
    property int searchRequestId: 0

    function formatLocationLabel(item: var): string {
        const parts = [];
        if (item.name)
            parts.push(item.name);
        if (item.admin1 && item.admin1 !== item.name)
            parts.push(item.admin1);
        if (item.country)
            parts.push(item.country);
        return parts.join(", ");
    }

    function searchLocations(query: string): void {
        const trimmed = query.trim();
        if (trimmed.length < 2) {
            searchResults = [];
            searching = false;
            searchAttempted = false;
            searchError = "";
            return;
        }

        const reqId = ++searchRequestId;
        searching = true;
        searchError = "";

        const lang = Qt.locale().name.split("_")[0] || "en";
        const url = `https://geocoding-api.open-meteo.com/v1/search?name=${encodeURIComponent(trimmed)}&count=6&language=${encodeURIComponent(lang)}&format=json`;

        const xhr = new XMLHttpRequest();
        xhr.onreadystatechange = () => {
            if (xhr.readyState !== XMLHttpRequest.DONE)
                return;
            if (reqId !== root.searchRequestId)
                return;

            root.searching = false;
            root.searchAttempted = true;

            if (xhr.status >= 200 && xhr.status < 300) {
                try {
                    const data = JSON.parse(xhr.responseText);
                    root.searchResults = data.results ?? [];
                } catch (e) {
                    root.searchResults = [];
                    root.searchError = qsTr("Failed to parse location results");
                }
            } else {
                root.searchResults = [];
                root.searchError = qsTr("Location search failed (HTTP %1)").arg(xhr.status);
            }
        };
        xhr.open("GET", url);
        xhr.send();
    }

    function applyWeatherLocation(value: string): void {
        const trimmed = value.trim();
        root.targetConfig.services.weatherLocation = trimmed;
        if (!trimmed)
            Weather.loc = "";
        Weather.reload();
    }

    title: qsTr("Language & region")

    ColumnLayout {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: parent.top
        width: root.cappedWidth
        spacing: Tokens.spacing.extraSmall / 2

        Timer {
            id: searchDebounce

            interval: 350
            repeat: false
            onTriggered: root.searchLocations(locationField.text)
        }

        // Language
        SectionHeader {
            first: true
            text: qsTr("Language")
        }

        // Read-only: the shell follows the system locale (no in-shell translations yet)
        ConnectedRect {
            Layout.fillWidth: true
            first: true
            last: true
            implicitHeight: localeLayout.implicitHeight + localeLayout.anchors.margins * 2

            RowLayout {
                id: localeLayout

                anchors.fill: parent
                anchors.margins: Tokens.padding.medium
                anchors.leftMargin: Tokens.padding.largeIncreased
                anchors.rightMargin: Tokens.padding.largeIncreased
                spacing: Tokens.spacing.medium

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 0

                    StyledText {
                        Layout.fillWidth: true
                        text: qsTr("System language")
                        font: Tokens.font.body.small
                        elide: Text.ElideRight
                    }

                    StyledText {
                        Layout.fillWidth: true
                        text: qsTr("Follows your system locale (%1)").arg(Qt.locale().name)
                        color: Colours.palette.m3outline
                        font: Tokens.font.label.small
                        elide: Text.ElideRight
                    }
                }

                StyledText {
                    text: Qt.locale().nativeLanguageName || Qt.locale().name
                    color: Colours.palette.m3onSurfaceVariant
                    font: Tokens.font.body.small
                }
            }
        }

        // Weather
        SectionHeader {
            text: qsTr("Weather")
        }

        ConnectedRect {
            first: true
            last: false
            Layout.fillWidth: true
            implicitHeight: activeWeatherLayout.implicitHeight + activeWeatherLayout.anchors.margins * 2

            RowLayout {
                id: activeWeatherLayout

                anchors.fill: parent
                anchors.margins: Tokens.padding.medium
                anchors.leftMargin: Tokens.padding.largeIncreased
                anchors.rightMargin: Tokens.padding.largeIncreased
                spacing: Tokens.spacing.medium

                MaterialIcon {
                    text: root.targetConfig.services.weatherLocation ? "location_on" : "my_location"
                    color: Colours.palette.m3primary
                    fontStyle: Tokens.font.icon.medium
                    fill: 1
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 0

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: Tokens.spacing.small

                        StyledText {
                            text: qsTr("Active location")
                            font: Tokens.font.body.small
                            elide: Text.ElideRight
                        }

                        PerMonitorStatusChip {
                            configNode: root.targetConfig.services
                            propertyName: "weatherLocation"
                        }

                        Item {
                            Layout.fillWidth: true
                        }
                    }

                    StyledText {
                        Layout.fillWidth: true
                        text: {
                            const configured = root.targetConfig.services.weatherLocation;
                            if (configured)
                                return Weather.city ? qsTr("%1 (%2)").arg(Weather.city).arg(configured) : configured;
                            return Weather.city ? qsTr("Automatic (IP-based) — %1").arg(Weather.city) : qsTr("Automatic (IP-based)");
                        }
                        color: Colours.palette.m3outline
                        font: Tokens.font.label.small
                        elide: Text.ElideRight
                    }
                }

                IconTextButton {
                    visible: Boolean(root.targetConfig.services.weatherLocation)
                    icon: "my_location"
                    text: qsTr("Auto")
                    type: TextButton.Tonal
                    onClicked: root.applyWeatherLocation("")
                }
            }
        }

        ConnectedRect {
            id: searchRow

            readonly property bool hasStatusOrResults: root.searchResults.length > 0 || root.searching || root.searchError !== "" || root.searchAttempted

            first: false
            last: !hasStatusOrResults
            Layout.fillWidth: true
            implicitHeight: searchLayout.implicitHeight + Tokens.padding.medium * 2

            RowLayout {
                id: searchLayout

                anchors.left: parent.left
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                anchors.leftMargin: Tokens.padding.largeIncreased
                anchors.rightMargin: Tokens.padding.largeIncreased
                spacing: Tokens.spacing.small

                StyledTextField {
                    id: locationField

                    Layout.fillWidth: true
                    verticalPadding: Tokens.padding.small
                    leadingIcon: "search"
                    placeholderText: qsTr("Search city or enter lat,lon")

                    onTextEdited: {
                        if (text.trim().length < 2) {
                            searchDebounce.stop();
                            root.searchResults = [];
                            root.searching = false;
                            root.searchAttempted = false;
                            root.searchError = "";
                        } else {
                            searchDebounce.restart();
                        }
                    }

                    onAccepted: {
                        if (text.trim().length > 0) {
                            searchDebounce.stop();
                            root.applyWeatherLocation(text);
                            root.searchResults = [];
                            root.searchAttempted = false;
                            root.searchError = "";
                        }
                    }
                }

                IconButton {
                    visible: locationField.text.length > 0
                    icon: "close"
                    type: IconButton.Text
                    onClicked: {
                        searchDebounce.stop();
                        locationField.clear();
                        root.searchResults = [];
                        root.searching = false;
                        root.searchAttempted = false;
                        root.searchError = "";
                    }
                }

                IconButton {
                    visible: locationField.text.trim().length > 0
                    icon: "check"
                    type: IconButton.Tonal
                    onClicked: {
                        searchDebounce.stop();
                        root.applyWeatherLocation(locationField.text);
                        root.searchResults = [];
                        root.searchAttempted = false;
                        root.searchError = "";
                    }
                }
            }
        }

        ConnectedRect {
            visible: root.searchResults.length === 0 && (root.searching || root.searchError !== "" || root.searchAttempted)
            first: false
            last: true
            Layout.fillWidth: true
            implicitHeight: statusText.implicitHeight + Tokens.padding.medium * 2

            StyledText {
                id: statusText

                anchors.left: parent.left
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                anchors.leftMargin: Tokens.padding.largeIncreased
                anchors.rightMargin: Tokens.padding.largeIncreased

                text: root.searching ? qsTr("Searching locations…") : (root.searchError !== "" ? root.searchError : qsTr("No matching locations found"))
                color: root.searchError !== "" ? Colours.palette.m3error : Colours.palette.m3outline
                font: Tokens.font.label.small
                elide: Text.ElideRight
            }
        }

        Repeater {
            model: root.searchResults

            RowButton {
                required property var modelData
                required property int index

                first: false
                last: index === root.searchResults.length - 1
                icon: "location_on"
                text: root.formatLocationLabel(modelData)
                subtext: `${Number(modelData.latitude).toFixed(4)}, ${Number(modelData.longitude).toFixed(4)}`
                trailingIcon: root.targetConfig.services.weatherLocation === `${modelData.latitude},${modelData.longitude}` ? "check" : ""
                onClicked: {
                    const coords = `${modelData.latitude},${modelData.longitude}`;
                    root.applyWeatherLocation(coords);
                    root.searchResults = [];
                    root.searchAttempted = false;
                    root.searchError = "";
                    locationField.clear();
                }
            }
        }

        // Units
        SectionHeader {
            text: qsTr("Units")
        }

        SelectRow {
            first: true
            label: qsTr("Temperature")
            subtext: qsTr("Units for weather temperatures")
            configNode: root.targetConfig.services
            propertyName: "useFahrenheit"
            menuItems: root.tempItems
            active: root.tempItems[root.targetConfig.services.useFahrenheit ? 1 : 0]
            onSelected: item => {
                root.targetConfig.services.useFahrenheit = root.tempItems.indexOf(item) === 1;
            }
        }

        SelectRow {
            last: true
            label: qsTr("System temperatures")
            subtext: qsTr("Units for CPU and GPU temperatures")
            configNode: root.targetConfig.services
            propertyName: "useFahrenheitPerformance"
            menuItems: root.tempItems
            active: root.tempItems[root.targetConfig.services.useFahrenheitPerformance ? 1 : 0]
            onSelected: item => {
                root.targetConfig.services.useFahrenheitPerformance = root.tempItems.indexOf(item) === 1;
            }
        }

        // Time & date
        SectionHeader {
            text: qsTr("Time & date")
        }

        SelectRow {
            first: true
            last: true
            label: qsTr("Clock format")
            subtext: qsTr("How times are shown across the shell")
            configNode: root.targetConfig.services
            propertyName: "useTwelveHourClock"
            menuItems: root.clockItems
            active: root.clockItems[root.targetConfig.services.useTwelveHourClock ? 1 : 0]
            onSelected: item => {
                root.targetConfig.services.useTwelveHourClock = root.clockItems.indexOf(item) === 1;
            }
        }
    }
}
