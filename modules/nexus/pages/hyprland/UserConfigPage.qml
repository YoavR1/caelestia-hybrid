pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Caelestia
import Caelestia.Config
import qs.components
import qs.components.controls
import qs.services
import qs.modules.nexus.common

PageBase {
    id: root

    readonly property string homeDir: Quickshell.env("HOME")
    readonly property string defaultUserConfig: `${homeDir}/.config/caelestia/hypr-user.lua`

    property var configFiles: []
    property string currentPath: ""
    property string savedText: ""
    property bool isDirty: false
    property bool loadingFile: false
    property bool reloading: false
    property string statusMessage: ""
    property bool statusIsError: false

    readonly property string currentLabel: {
        const match = configFiles.find(item => item.path === currentPath);
        return match ? match.label : formatLabel(currentPath);
    }

    readonly property int lineCount: editorArea.text.length === 0 ? 0 : editorArea.text.split("\n").length

    function formatLabel(path: string): string {
        if (!path)
            return qsTr("Select file");
        const prefix = `${homeDir}/.config/`;
        return path.startsWith(prefix) ? path.slice(prefix.length) : path;
    }

    function setStatus(message: string, isError: bool): void {
        root.statusMessage = message;
        root.statusIsError = isError;
    }

    function selectFile(path: string): void {
        if (!path || path === root.currentPath)
            return;
        root.statusMessage = "";
        root.loadingFile = true;
        root.currentPath = path;
        if (CUtils.fileExists(path)) {
            configFileView.reload();
        } else {
            applyLoadedText("");
        }
    }

    function applyLoadedText(content: string): void {
        root.loadingFile = true;
        root.savedText = content;
        editorArea.text = content;
        root.isDirty = false;
        root.loadingFile = false;
    }

    function saveCurrentFile(triggerReload: bool): void {
        if (!root.currentPath)
            return;

        const content = editorArea.text;
        let ok = false;
        try {
            ok = CUtils.writeFile(root.currentPath, content);
        } catch (e) {
            ok = false;
        }

        if (!ok) {
            root.setStatus(qsTr("Failed to write %1").arg(root.currentLabel), true);
            return;
        }

        root.savedText = content;
        root.isDirty = false;

        if (triggerReload) {
            reloadHyprland(qsTr("Saved %1").arg(root.currentLabel));
        } else {
            root.setStatus(qsTr("Saved %1").arg(root.currentLabel), false);
        }
    }

    function revertChanges(): void {
        if (!root.isDirty)
            return;
        root.loadingFile = true;
        editorArea.text = root.savedText;
        root.isDirty = false;
        root.loadingFile = false;
        root.setStatus(qsTr("Reverted unsaved changes"), false);
    }

    function openInTerminal(): void {
        if (!root.currentPath)
            return;
        const configured = GlobalConfig.general.apps.terminal;
        const term = (configured && configured.length > 0) ? Array.from(configured) : ["ghostty", "-e"];
        Quickshell.execDetached([...term, "micro", root.currentPath]);
        root.setStatus(qsTr("Opened %1 in micro").arg(root.currentLabel), false);
    }

    function reloadHyprland(prefixMessage: string): void {
        if (root.reloading)
            return;
        root.reloading = true;
        reloadProc.prefixMessage = prefixMessage;
        reloadProc.outputBuffer = "";
        reloadProc.errorBuffer = "";
        reloadProc.running = true;
    }

    title: qsTr("User configuration")
    isSubPage: true

    Component.onCompleted: discoverProc.running = true

    ColumnLayout {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: parent.top
        width: root.cappedWidth
        spacing: Tokens.spacing.extraSmall / 2

        Process {
            id: discoverProc

            property string outputBuffer: ""

            command: ["sh", "-c", `
                for p in \
                    "$HOME/.config/caelestia/hypr-user.lua" \
                    "$HOME/.config/caelestia/hypr-user.conf" \
                    "$HOME/.config/caelestia/hypr-vars.lua" \
                    "$HOME/.config/caelestia/hypr-vars.conf" \
                    "$HOME/.config/hypr/hyprland.conf" \
                    "$HOME/.config/hypr/user.conf" \
                    "$HOME/.config/hypr/hyprland.lua" \
                    "$HOME/.config/hypr/variables.lua"; do
                    [ -f "$p" ] && printf '%s\n' "$p"
                done
                if [ -d "$HOME/.config/hypr/hyprland" ]; then
                    find "$HOME/.config/hypr/hyprland" -maxdepth 1 -type f \\( -name '*.lua' -o -name '*.conf' \\) | sort
                fi
            `]

            stdout: SplitParser {
                onRead: line => {
                    const trimmed = line.trim();
                    if (trimmed.length > 0)
                        discoverProc.outputBuffer += trimmed + "\n";
                }
            }

            onExited: (exitCode, exitStatus) => {
                const seen = new Set();
                const items = [];
                const lines = discoverProc.outputBuffer.split("\n");
                for (const raw of lines) {
                    const path = raw.trim();
                    if (!path || seen.has(path))
                        continue;
                    seen.add(path);
                    items.push({
                        label: root.formatLabel(path),
                        path: path
                    });
                }

                if (items.length === 0) {
                    items.push({
                        label: root.formatLabel(root.defaultUserConfig),
                        path: root.defaultUserConfig
                    });
                }

                discoverProc.outputBuffer = "";
                root.configFiles = items;

                if (!root.currentPath) {
                    const primary = items.find(i => i.path === root.defaultUserConfig)
                        ?? items.find(i => i.path.endsWith("/hyprland.conf"))
                        ?? items[0];
                    if (primary)
                        root.selectFile(primary.path);
                }
            }
        }

        Process {
            id: reloadProc

            property string prefixMessage: ""
            property string outputBuffer: ""
            property string errorBuffer: ""

            command: ["hyprctl", "reload"]

            stdout: SplitParser {
                onRead: line => {
                    reloadProc.outputBuffer += line + "\n";
                }
            }

            stderr: SplitParser {
                onRead: line => {
                    reloadProc.errorBuffer += line + "\n";
                }
            }

            onExited: (exitCode, exitStatus) => {
                root.reloading = false;
                const detail = (reloadProc.errorBuffer || reloadProc.outputBuffer).trim();
                if (exitCode === 0) {
                    const msg = reloadProc.prefixMessage
                        ? qsTr("%1 and reloaded Hyprland").arg(reloadProc.prefixMessage)
                        : qsTr("Hyprland reloaded");
                    root.setStatus(msg, false);
                } else {
                    const errText = detail || qsTr("hyprctl reload exited with code %1").arg(exitCode);
                    root.setStatus(errText, true);
                }
            }
        }

        FileView {
            id: configFileView

            path: root.currentPath
            watchChanges: true
            printErrors: false

            onLoaded: root.applyLoadedText(text())
            onFileChanged: {
                if (!root.isDirty)
                    reload();
            }
            onLoadFailed: err => {
                if (root.loadingFile)
                    root.applyLoadedText("");
            }
        }

        Variants {
            id: fileMenuVariants

            model: root.configFiles

            MenuItem {
                required property var modelData

                text: modelData.label
                icon: modelData.path.endsWith(".lua") ? "code" : "tune"
                onClicked: root.selectFile(modelData.path)
            }
        }

        SectionHeader {
            first: true
            text: qsTr("Config file")
        }

        SelectRow {
            first: true
            last: true
            label: qsTr("Active file")
            subtext: root.currentPath || qsTr("No config file selected")
            menuItems: fileMenuVariants.instances
            active: menuItems.find(i => i.text === root.currentLabel) ?? null
            fallbackIcon: "description"
            fallbackText: root.currentLabel
        }

        SectionHeader {
            text: qsTr("Inline editor")
        }

        ConnectedRect {
            first: true
            last: true
            Layout.fillWidth: true
            implicitHeight: editorCardLayout.implicitHeight + Tokens.padding.large * 2

            ColumnLayout {
                id: editorCardLayout

                anchors.fill: parent
                anchors.margins: Tokens.padding.large
                spacing: Tokens.spacing.medium

                RowLayout {
                    Layout.fillWidth: true
                    spacing: Tokens.spacing.small

                    MaterialIcon {
                        text: root.currentPath.endsWith(".lua") ? "code" : "tune"
                        color: Colours.palette.m3primary
                        fontStyle: Tokens.font.icon.medium
                    }

                    StyledText {
                        Layout.fillWidth: true
                        text: root.currentLabel
                        font: Tokens.font.body.medium
                        elide: Text.ElideMiddle
                    }

                    StyledRect {
                        visible: root.isDirty
                        radius: Tokens.rounding.full
                        color: Colours.palette.m3tertiaryContainer
                        implicitWidth: modifiedRow.implicitWidth + Tokens.padding.medium * 2
                        implicitHeight: modifiedRow.implicitHeight + Tokens.padding.extraSmall * 2

                        RowLayout {
                            id: modifiedRow

                            anchors.centerIn: parent
                            spacing: Tokens.spacing.extraSmall

                            MaterialIcon {
                                text: "edit"
                                color: Colours.palette.m3onTertiaryContainer
                                fontStyle: Tokens.font.icon.small
                            }

                            StyledText {
                                text: qsTr("Modified")
                                color: Colours.palette.m3onTertiaryContainer
                                font: Tokens.font.label.small
                            }
                        }
                    }

                    StyledText {
                        text: qsTr("%1 lines").arg(root.lineCount)
                        color: Colours.palette.m3outline
                        font: Tokens.font.label.small
                    }
                }

                StyledRect {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 360
                    radius: Tokens.rounding.medium
                    color: Colours.tPalette.m3surfaceContainerLow
                    border.width: editorArea.activeFocus ? 2 : 1
                    border.color: editorArea.activeFocus ? Colours.palette.m3primary : Colours.palette.m3outlineVariant

                    Behavior on border.color {
                        CAnim {}
                    }

                    ScrollView {
                        id: editorScroll

                        anchors.fill: parent
                        anchors.margins: Tokens.padding.small
                        clip: true
                        ScrollBar.horizontal.policy: ScrollBar.AsNeeded
                        ScrollBar.vertical.policy: ScrollBar.AsNeeded

                        TextArea {
                            id: editorArea

                            color: Colours.palette.m3onSurface
                            selectionColor: Qt.alpha(Colours.palette.m3primary, 0.4)
                            selectedTextColor: color
                            font: Tokens.font.mono.small
                            wrapMode: TextEdit.NoWrap
                            selectByMouse: true
                            tabStopDistance: 40
                            background: null
                            placeholderText: qsTr("# Add Hyprland user configuration here...")
                            placeholderTextColor: Colours.palette.m3outline

                            onTextChanged: {
                                if (root.loadingFile)
                                    return;
                                root.isDirty = (text !== root.savedText);
                                if (root.statusMessage)
                                    root.statusMessage = "";
                            }
                        }
                    }
                }

                Flow {
                    Layout.fillWidth: true
                    spacing: Tokens.spacing.small

                    IconTextButton {
                        icon: "save"
                        text: qsTr("Save & Reload")
                        type: ButtonBase.Filled
                        disabled: !root.currentPath || root.reloading || (!root.isDirty && CUtils.fileExists(root.currentPath))
                        onClicked: root.saveCurrentFile(true)
                    }

                    IconTextButton {
                        icon: "undo"
                        text: qsTr("Revert")
                        type: ButtonBase.Tonal
                        disabled: !root.isDirty
                        onClicked: root.revertChanges()
                    }

                    IconTextButton {
                        icon: "terminal"
                        text: qsTr("Open in Terminal (micro)")
                        type: ButtonBase.Tonal
                        disabled: !root.currentPath
                        onClicked: root.openInTerminal()
                    }

                    IconTextButton {
                        icon: "refresh"
                        text: qsTr("Reload Hyprland")
                        type: ButtonBase.Tonal
                        disabled: root.reloading
                        onClicked: root.reloadHyprland("")
                    }
                }
            }
        }

        ConnectedRect {
            visible: root.statusMessage.length > 0
            first: true
            last: true
            Layout.fillWidth: true
            Layout.topMargin: Tokens.spacing.small
            color: root.statusIsError ? Colours.palette.m3errorContainer : Colours.palette.m3secondaryContainer
            implicitHeight: statusRow.implicitHeight + Tokens.padding.medium * 2

            RowLayout {
                id: statusRow

                anchors.fill: parent
                anchors.margins: Tokens.padding.medium
                anchors.leftMargin: Tokens.padding.largeIncreased
                anchors.rightMargin: Tokens.padding.largeIncreased
                spacing: Tokens.spacing.small

                MaterialIcon {
                    text: root.statusIsError ? "error" : "check_circle"
                    color: root.statusIsError ? Colours.palette.m3onErrorContainer : Colours.palette.m3onSecondaryContainer
                    fontStyle: Tokens.font.icon.medium
                    fill: 1
                }

                StyledText {
                    Layout.fillWidth: true
                    text: root.statusMessage
                    color: root.statusIsError ? Colours.palette.m3onErrorContainer : Colours.palette.m3onSecondaryContainer
                    font: Tokens.font.body.small
                    wrapMode: Text.Wrap
                }

                IconButton {
                    icon: "close"
                    font: Tokens.font.icon.small
                    type: IconButton.Text
                    inactiveOnColour: root.statusIsError ? Colours.palette.m3onErrorContainer : Colours.palette.m3onSecondaryContainer
                    onClicked: root.statusMessage = ""
                }
            }
        }
    }
}
