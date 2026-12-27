pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Caelestia.Config
import qs.components
import qs.components.controls
import qs.services
import qs.modules.nexus.common

PageBase {
    id: root

    readonly property string query: searchField.text.trim().toLowerCase()
    readonly property var filteredRepo: filterUpdates(SystemUpdates.repoUpdates, query)
    readonly property var filteredAur: filterUpdates(SystemUpdates.aurUpdates, query)
    readonly property var filteredFlatpak: filterUpdates(SystemUpdates.flatpakUpdates, query)

    function filterUpdates(list: var, q: string): var {
        if (!q)
            return list;
        return list.filter(item => {
            const nameMatch = (item.name ?? "").toLowerCase().includes(q);
            const idMatch = (item.id ?? "").toLowerCase().includes(q);
            return nameMatch || idMatch;
        });
    }

    function formattedLastChecked(): string {
        if (SystemUpdates.lastCheckedMs <= 0 || !SystemUpdates.lastChecked)
            return qsTr("Not checked yet");
        const fmt = GlobalConfig.services.useTwelveHourClock ? "h:mm AP" : "HH:mm";
        return qsTr("Last checked: %1").arg(Qt.formatDateTime(SystemUpdates.lastChecked, fmt));
    }

    title: qsTr("Updates")
    Component.onCompleted: SystemUpdates.checkIfStale()

    ColumnLayout {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: parent.top
        width: root.cappedWidth
        spacing: Tokens.spacing.extraSmall / 2

        // Summary card
        ConnectedRect {
            Layout.fillWidth: true
            first: true
            last: true
            implicitHeight: summaryLayout.implicitHeight + Tokens.padding.large * 2

            ColumnLayout {
                id: summaryLayout

                anchors.fill: parent
                anchors.margins: Tokens.padding.large
                spacing: Tokens.spacing.medium

                RowLayout {
                    Layout.fillWidth: true
                    spacing: Tokens.spacing.medium

                    MaterialIcon {
                        text: SystemUpdates.checking ? "sync" : SystemUpdates.totalCount > 0 ? "system_update_alt" : "check_circle"
                        color: SystemUpdates.totalCount > 0 ? Colours.palette.m3primary : Colours.palette.m3onSurfaceVariant
                        fontStyle: Tokens.font.icon.large
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: Tokens.spacing.extraSmall / 2

                        StyledText {
                            Layout.fillWidth: true
                            text: {
                                if (SystemUpdates.checking)
                                    return qsTr("Checking for updates…");
                                if (SystemUpdates.totalCount === 0)
                                    return qsTr("System is up to date");
                                return qsTr("%1 pending updates").arg(SystemUpdates.totalCount);
                            }
                            font: Tokens.font.title.medium
                            elide: Text.ElideRight
                        }

                        StyledText {
                            Layout.fillWidth: true
                            text: qsTr("%1 repo · %2 AUR · %3 Flatpak").arg(SystemUpdates.repoUpdates.length).arg(SystemUpdates.aurUpdates.length).arg(SystemUpdates.flatpakUpdates.length)
                            color: Colours.palette.m3onSurfaceVariant
                            font: Tokens.font.body.small
                            elide: Text.ElideRight
                        }

                        StyledText {
                            Layout.fillWidth: true
                            text: root.formattedLastChecked()
                            color: Colours.palette.m3outline
                            font: Tokens.font.label.small
                            elide: Text.ElideRight
                        }
                    }
                }

                StyledText {
                    Layout.fillWidth: true
                    visible: SystemUpdates.error.length > 0
                    text: SystemUpdates.error
                    color: Colours.palette.m3error
                    font: Tokens.font.body.small
                    wrapMode: Text.WrapAtWordBoundaryOrAnywhere
                }

                RowLayout {
                    Layout.fillWidth: true
                    spacing: Tokens.spacing.small

                    IconTextButton {
                        icon: "refresh"
                        text: SystemUpdates.checking ? qsTr("Checking…") : qsTr("Check now")
                        type: TextButton.Tonal
                        disabled: SystemUpdates.checking
                        onClicked: SystemUpdates.check(true)
                    }

                    IconTextButton {
                        icon: "system_update_alt"
                        text: SystemUpdates.updating ? qsTr("Updating…") : qsTr("Update system")
                        type: TextButton.Filled
                        disabled: SystemUpdates.updating || SystemUpdates.checking || SystemUpdates.totalCount === 0
                        onClicked: SystemUpdates.runSystemUpdate()
                    }
                }
            }
        }

        // Search filter
        StyledTextField {
            id: searchField

            Layout.fillWidth: true
            Layout.topMargin: Tokens.spacing.medium
            visible: SystemUpdates.totalCount > 0
            placeholderText: qsTr("Filter packages...")
            leadingIcon: "search"
        }

        // Official Repositories
        SectionHeader {
            visible: root.filteredRepo.length > 0
            text: qsTr("Official Repositories (%1)").arg(root.filteredRepo.length)
        }

        Repeater {
            model: root.filteredRepo

            delegate: InfoRow {
                required property int index
                required property var modelData

                first: index === 0
                last: index === root.filteredRepo.length - 1
                icon: "inventory_2"
                label: modelData.name
                subtext: qsTr("Official repository")
                value: modelData.oldVersion ? `${modelData.oldVersion} → ${modelData.newVersion}` : modelData.newVersion
            }
        }

        // AUR
        SectionHeader {
            visible: root.filteredAur.length > 0
            text: qsTr("AUR (%1)").arg(root.filteredAur.length)
        }

        Repeater {
            model: root.filteredAur

            delegate: InfoRow {
                required property int index
                required property var modelData

                first: index === 0
                last: index === root.filteredAur.length - 1
                icon: "build"
                label: modelData.name
                subtext: qsTr("AUR")
                value: modelData.oldVersion ? `${modelData.oldVersion} → ${modelData.newVersion}` : modelData.newVersion
            }
        }

        // Flatpak
        SectionHeader {
            visible: root.filteredFlatpak.length > 0
            text: qsTr("Flatpak (%1)").arg(root.filteredFlatpak.length)
        }

        Repeater {
            model: root.filteredFlatpak

            delegate: InfoRow {
                required property int index
                required property var modelData

                first: index === 0
                last: index === root.filteredFlatpak.length - 1
                icon: "apps"
                label: modelData.name
                subtext: modelData.id || qsTr("Flatpak")
                value: modelData.newVersion || qsTr("Update available")
            }
        }

        // Empty filter state
        StyledText {
            Layout.fillWidth: true
            Layout.topMargin: Tokens.spacing.medium
            visible: SystemUpdates.totalCount > 0 && root.filteredRepo.length === 0 && root.filteredAur.length === 0 && root.filteredFlatpak.length === 0
            text: qsTr("No packages match \"%1\".").arg(searchField.text.trim())
            color: Colours.palette.m3outline
            font: Tokens.font.body.medium
            horizontalAlignment: Text.AlignHCenter
        }
    }
}
