pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Caelestia
import Caelestia.Config
import Caelestia.Plugins
import Caelestia.Components
import qs.components
import qs.components.controls
import qs.services
import qs.modules.nexus.common

PageBase {
    id: root

    readonly property var builtInIds: new Set([
        "deeadly137/desktoplyrics",
        "deeadly137/desktoppet",
        "deeadly137/pipmanager",
        "deeadly137/windowswitcher",
        "deeadly137/dock",
        "deeadly137/discordrpc",
        "deeadly137/autogamemode",
        "deeadly137/bettersidebar",
        "deeadly137/taskbarplus",
        "deeadly137/wallfinder",
        "deeadly137/dashterminal",
        "deeadly137/launcherplus",
        "deeadly137/tailscale",
        "evergreenpro/dashplus"
    ])
    readonly property var installedPlugins: Array.from(Plugins.plugins).map(installedCard)
    readonly property var installedIds: installedPlugins.map(plugin => plugin.id)
    readonly property var installedIdSet: new Set(installedIds)
    readonly property var storePlugins: Array.from(PluginList.plugins).filter(plugin => !installedIdSet.has(plugin.id)).map(plugin => Object.assign({}, plugin, {
            installed: false,
            isBuiltIn: !installedIdSet.has(plugin.id) && builtInIds.has(plugin.id)
        }))

    function openPlugin(plugin): void {
        nState.selectedPluginDir = plugin.dir;
        nState.openSubPage(1);
    }

    function installedCard(plugin) {
        const banner = plugin.bannerSource ?? "";
        const logo = plugin.logoSource ?? "";
        const name = plugin.displayName || plugin.name || plugin.dir.slice(plugin.dir.lastIndexOf("/") + 1);

        return {
            dir: plugin.dir,
            id: plugin.id,
            name: name,
            author: plugin.author || qsTr("Unknown"),
            description: plugin.description ?? "",
            icon: plugin.icon || "extension",
            version: plugin.version ?? "",
            tags: Array.from(plugin.tags ?? []),
            banner: banner,
            logo: logo,
            image: banner,
            valid: plugin.valid,
            error: plugin.error ?? "",
            installed: true
        };
    }

    title: qsTr("Plugins")
    maxWidth: Tokens.sizes.nexus.maxContentWidth * 2
    horizontalPadding: Tokens.padding.extraLarge

    ColumnLayout {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: parent.top
        width: root.cappedWidth
        spacing: Tokens.spacing.extraSmall / 2

        Connections {
            function onInstallFinished(pluginId, success, message): void {
                if (!success) {
                    Toaster.toast(qsTr("Plugin installation failed"), message, "error");
                    return;
                }

                const plugin = Array.from(Plugins.plugins).find(p => p.id === pluginId);

                // Installed plugins start disabled, since enabling one runs its QML
                const toastMessage = plugin && !plugin.enabled ? qsTr("%1 - enable it to use it").arg(pluginId) : pluginId;
                Toaster.toast(qsTr("Plugin installed"), toastMessage, "extension");

                if (plugin)
                    root.openPlugin(plugin);
            }

            target: Plugins
        }

        // Installed
        SectionHeader {
            first: true
            text: qsTr("Installed plugins")
            color: Colours.palette.m3onSurface
            font: Tokens.font.title.medium
        }

        StyledText {
            Layout.fillWidth: true
            Layout.topMargin: Tokens.spacing.small
            visible: root.installedPlugins.length === 0
            text: qsTr("No plugins installed.")
            color: Colours.palette.m3outline
            font: Tokens.font.body.medium
        }

        PluginGrid {
            plugins: root.installedPlugins
        }

        // Store
        SectionHeader {
            text: qsTr("Browse plugins")
            color: Colours.palette.m3onSurface
            font: Tokens.font.title.medium
        }

        StyledText {
            Layout.fillWidth: true
            Layout.topMargin: Tokens.spacing.small
            visible: PluginList.loading
            text: qsTr("Loading plugins...")
            color: Colours.palette.m3outline
            font: Tokens.font.body.medium
        }

        StyledText {
            Layout.fillWidth: true
            Layout.topMargin: Tokens.spacing.small
            visible: PluginList.error.length > 0
            text: qsTr("Could not load plugin list: %1").arg(PluginList.error)
            color: Colours.palette.m3error
            font: Tokens.font.body.medium
            wrapMode: Text.WrapAtWordBoundaryOrAnywhere
        }

        StyledText {
            Layout.fillWidth: true
            Layout.topMargin: Tokens.spacing.small
            visible: !PluginList.loading && PluginList.error.length === 0 && root.storePlugins.length === 0
            text: qsTr("No plugins available.")
            color: Colours.palette.m3outline
            font: Tokens.font.body.medium
        }

        StyledText {
            Layout.fillWidth: true
            Layout.topMargin: Tokens.spacing.small
            visible: Plugins.installError.length > 0
            text: qsTr("Installation failed: %1").arg(Plugins.installError)
            color: Colours.palette.m3error
            font: Tokens.font.body.medium
            wrapMode: Text.WrapAtWordBoundaryOrAnywhere
        }

        PluginGrid {
            plugins: root.storePlugins
        }
    }

    component PluginGrid: GridLayout {
        id: grid

        property alias plugins: repeater.model

        Layout.fillWidth: true
        columns: Math.max(1, Math.floor((width + columnSpacing) / (300 + columnSpacing)))
        rowSpacing: Tokens.spacing.large
        columnSpacing: Tokens.spacing.large

        Repeater {
            id: repeater

            delegate: PluginCard {
                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.preferredWidth: 1
            }
        }
    }

    component PluginCard: StyledRect {
        id: plugin

        required property int index
        required property var modelData

        readonly property bool isInstalled: modelData.installed ?? false
        readonly property bool isBuiltIn: modelData.isBuiltIn ?? false

        implicitWidth: 300
        implicitHeight: heroWrapper.implicitHeight + detailLayout.implicitHeight + detailLayout.anchors.topMargin + detailLayout.anchors.margins
        color: Colours.tPalette.m3surfaceContainer
        radius: Tokens.rounding.extraLarge

        StyledClippingRect {
            id: heroWrapper

            anchors.left: parent.left
            anchors.right: parent.right
            implicitHeight: width * 9 / 16

            color: Colours.layer(Colours.palette.m3surfaceContainerHighest, 2)
            radius: Tokens.rounding.extraLarge

            MaterialIcon {
                anchors.centerIn: parent
                text: "image"
                color: Colours.palette.m3outline
                fontStyle: Tokens.font.icon.extraLarge
                opacity: 1 - heroImage.opacity
            }

            Image {
                id: heroImage

                anchors.fill: parent
                source: plugin.modelData.banner ?? plugin.modelData.image ?? ""
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
                retainWhileLoading: true
                opacity: status === Image.Ready ? 1 : 0

                Behavior on opacity {
                    Anim {
                        type: Anim.SlowEffects
                    }
                }
            }

            StyledRect {
                id: logoBadge

                readonly property real badgeSize: Math.round(Tokens.font.icon.large.pointSize * 3.2)

                anchors.left: parent.left
                anchors.top: parent.top
                anchors.margins: Tokens.padding.large
                implicitWidth: badgeSize
                implicitHeight: badgeSize
                radius: Tokens.rounding.large
                color: Colours.tPalette.m3surfaceContainerHigh

                Image {
                    id: logoImage

                    anchors.fill: parent
                    anchors.margins: Tokens.padding.small
                    source: plugin.modelData.logo ?? ""
                    fillMode: Image.PreserveAspectFit
                    asynchronous: true
                    mipmap: true
                    visible: source !== "" && status === Image.Ready
                }

                MaterialIcon {
                    anchors.centerIn: parent
                    visible: !logoImage.visible
                    text: plugin.modelData.icon || "extension" // manifests report "" for a missing icon
                    color: Colours.palette.m3primary
                    fontStyle: Tokens.font.icon.medium
                }
            }

            // Invalid manifests and contested ids are still listed, so the shell does not silently
            // drop a plugin the user installed; say why it will not load.
            StyledRect {
                visible: !(plugin.modelData.valid ?? true)
                anchors.right: parent.right
                anchors.top: parent.top
                anchors.margins: Tokens.padding.large
                implicitWidth: invalidRow.implicitWidth + Tokens.padding.medium * 2
                implicitHeight: invalidRow.implicitHeight + Tokens.padding.extraSmall * 2
                radius: Tokens.rounding.full
                color: Colours.palette.m3errorContainer

                RowLayout {
                    id: invalidRow

                    anchors.centerIn: parent
                    spacing: Tokens.spacing.extraSmall

                    MaterialIcon {
                        text: "error"
                        color: Colours.palette.m3onErrorContainer
                        fontStyle: Tokens.font.icon.small
                    }

                    StyledText {
                        text: qsTr("Invalid")
                        color: Colours.palette.m3onErrorContainer
                        font: Tokens.font.label.small
                    }
                }
            }
        }

        ColumnLayout {
            id: detailLayout

            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: heroWrapper.bottom
            anchors.bottom: parent.bottom
            anchors.margins: Tokens.padding.large
            anchors.topMargin: Tokens.spacing.medium

            spacing: Tokens.spacing.extraSmall

            StyledText {
                Layout.fillWidth: true
                text: plugin.modelData.name
                font: Tokens.font.title.builders.medium.width(110).build()
                wrapMode: Text.WrapAtWordBoundaryOrAnywhere
            }

            StyledText {
                Layout.topMargin: -parent.spacing / 2
                Layout.fillWidth: true
                text: qsTr("By %1").arg(plugin.modelData.author)
                color: Colours.palette.m3outline
                font: Tokens.font.body.small
                wrapMode: Text.WrapAtWordBoundaryOrAnywhere
            }

            StyledText {
                Layout.fillWidth: true
                Layout.topMargin: Tokens.spacing.extraSmall
                visible: !(plugin.modelData.valid ?? true)
                text: plugin.modelData.error || qsTr("Invalid manifest")
                color: Colours.palette.m3error
                font: Tokens.font.body.small
                wrapMode: Text.WrapAtWordBoundaryOrAnywhere
                maximumLineCount: 3
                elide: Text.ElideRight
            }

            StyledText {
                Layout.topMargin: Tokens.spacing.extraSmall
                Layout.fillWidth: true
                Layout.fillHeight: true
                text: plugin.modelData.description
                color: Colours.palette.m3onSurfaceVariant
                font: Tokens.font.body.small
                wrapMode: Text.WrapAtWordBoundaryOrAnywhere
            }

            Flow {
                Layout.topMargin: Tokens.spacing.small
                Layout.fillWidth: true
                spacing: Tokens.spacing.extraSmall

                Repeater {
                    model: plugin.modelData.tags

                    StyledRect {
                        required property string modelData

                        color: Colours.palette.m3tertiaryContainer
                        radius: Tokens.rounding.full

                        implicitWidth: tagText.implicitWidth + Tokens.padding.medium * 2
                        implicitHeight: tagText.implicitHeight + Tokens.padding.extraSmall * 2

                        StyledText {
                            id: tagText

                            anchors.centerIn: parent
                            text: parent.modelData
                            color: Colours.palette.m3onTertiaryContainer
                            font: Tokens.font.label.small
                        }
                    }
                }
            }

            Loader {
                Layout.topMargin: Tokens.spacing.medium
                Layout.fillWidth: true

                active: !plugin.isInstalled
                visible: active

                sourceComponent: ButtonRow {
                    spacing: Tokens.spacing.extraSmall

                    TextButton {
                        readonly property bool installingThis: Plugins.installingPlugin === plugin.modelData.id

                        isRound: true
                        shapeMorph: true
                        fillWidth: true
                        type: plugin.isBuiltIn ? TextButton.Tonal : TextButton.Filled
                        text: plugin.isBuiltIn ? qsTr("Built-in") : (installingThis ? qsTr("Cancel") : qsTr("Install"))
                        disabled: plugin.isBuiltIn || (Plugins.installing && !installingThis) || !(plugin.modelData.repo ?? "")
                        font: Tokens.font.body.builders.small.width(110).build()
                        onClicked: {
                            if (plugin.isBuiltIn)
                                return;

                            if (installingThis) {
                                Plugins.cancelInstall();
                                return;
                            }

                            Plugins.installPlugin(plugin.modelData.repo, plugin.modelData.path ?? "", plugin.modelData.id);
                        }
                    }

                    IconButton {
                        isRound: true
                        shapeMorph: true
                        icon: "home"
                        type: IconButton.Tonal
                        implicitWidth: implicitHeight + Tokens.padding.small * 2
                        onClicked: Qt.openUrlExternally(plugin.modelData.repo)
                    }
                }
            }
        }

        HoverHandler {
            cursorShape: plugin.isInstalled ? Qt.PointingHandCursor : Qt.ArrowCursor
        }

        TapHandler {
            enabled: plugin.isInstalled
            acceptedButtons: Qt.LeftButton
            onTapped: root.openPlugin(plugin.modelData)
        }
    }
}
