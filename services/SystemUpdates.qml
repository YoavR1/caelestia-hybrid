pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Caelestia.Config

Singleton {
    id: root

    property bool checking: false
    property bool updating: false
    property var repoUpdates: []
    property var aurUpdates: []
    property var flatpakUpdates: []
    readonly property int totalCount: repoUpdates.length + aurUpdates.length + flatpakUpdates.length

    property double lastCheckedMs: 0
    property var lastChecked: null
    property string error: ""

    readonly property int cooldownMs: 5 * 60 * 1000

    property int _pendingChecks: 0
    property var _errors: []
    property var _repoTmp: []
    property var _aurTmp: []
    property var _flatpakTmp: []

    function checkIfStale(): void {
        check(false);
    }

    function check(force: bool): void {
        if (checking)
            return;
        if (!force && lastCheckedMs > 0 && (Date.now() - lastCheckedMs) < cooldownMs)
            return;

        checking = true;
        error = "";
        _errors = [];
        _repoTmp = [];
        _aurTmp = [];
        _flatpakTmp = [];
        _pendingChecks = 3;

        repoProc.running = true;
        aurProc.running = true;
        flatpakProc.running = true;
    }

    function runSystemUpdate(): void {
        if (updating)
            return;

        const configured = GlobalConfig.general.apps.terminal;
        const term = (configured && configured.length > 0) ? Array.from(configured) : ["ghostty", "-e"];
        const updateCmd = flatpakUpdates.length > 0 ? "paru -Syu && flatpak update" : "paru -Syu";
        const script = `${updateCmd}; echo ''; echo 'Press Enter to close...'; read -r _`;

        updating = true;
        updateProc.command = [...term, `${Quickshell.shellDir}/assets/wrap_term_launch.sh`, "sh", "-c", script];
        updateProc.running = true;
    }

    function _parseArchLines(text: string, source: string): var {
        const items = [];
        const lines = text.split("\n");
        for (let i = 0; i < lines.length; i++) {
            const line = lines[i].trim();
            if (!line)
                continue;
            const m = line.match(/^(\S+)\s+(\S+)\s+->\s+(\S+)$/);
            if (m) {
                items.push({
                    name: m[1],
                    oldVersion: m[2],
                    newVersion: m[3],
                    source: source
                });
            }
        }
        return items;
    }

    function _parseFlatpakLines(text: string): var {
        const items = [];
        const lines = text.split("\n");
        for (let i = 0; i < lines.length; i++) {
            const line = lines[i].trim();
            if (!line)
                continue;
            const parts = line.split("\t");
            const appId = (parts[0] ?? "").trim();
            if (!appId || appId === "Application ID")
                continue;
            const name = (parts[1] ?? "").trim() || appId;
            const newVersion = (parts[2] ?? "").trim();
            items.push({
                id: appId,
                name: name,
                oldVersion: "",
                newVersion: newVersion,
                source: "flatpak"
            });
        }
        return items;
    }

    function _finishCheck(): void {
        _pendingChecks--;
        if (_pendingChecks > 0)
            return;

        repoUpdates = _repoTmp;
        aurUpdates = _aurTmp;
        flatpakUpdates = _flatpakTmp;
        lastCheckedMs = Date.now();
        lastChecked = new Date(lastCheckedMs);
        error = _errors.join(" • ");
        checking = false;
    }

    Process {
        id: repoProc

        property string outText: ""
        property string errText: ""

        command: ["checkupdates"]
        stdout: StdioCollector {
            onStreamFinished: repoProc.outText = text
        }
        stderr: StdioCollector {
            onStreamFinished: repoProc.errText = text
        }
        onExited: exitCode => {
            if (exitCode === 0) {
                root._repoTmp = root._parseArchLines(outText, "repo");
            } else if (exitCode === 2) {
                root._repoTmp = [];
            } else {
                const msg = errText.trim();
                root._errors.push(msg ? qsTr("Repo check failed: %1").arg(msg) : qsTr("Repo check failed (exit %1)").arg(exitCode));
            }
            outText = "";
            errText = "";
            root._finishCheck();
        }
    }

    Process {
        id: aurProc

        property string outText: ""
        property string errText: ""

        command: ["paru", "--color", "never", "-Qua"]
        stdout: StdioCollector {
            onStreamFinished: aurProc.outText = text
        }
        stderr: StdioCollector {
            onStreamFinished: aurProc.errText = text
        }
        onExited: exitCode => {
            if (exitCode === 0) {
                root._aurTmp = root._parseArchLines(outText, "aur");
            } else if (exitCode === 1 && !errText.trim()) {
                root._aurTmp = [];
            } else {
                const msg = errText.trim();
                root._errors.push(msg ? qsTr("AUR check failed: %1").arg(msg) : qsTr("AUR check failed (exit %1)").arg(exitCode));
            }
            outText = "";
            errText = "";
            root._finishCheck();
        }
    }

    Process {
        id: flatpakProc

        property string outText: ""
        property string errText: ""

        command: ["flatpak", "remote-ls", "--updates", "--columns=application,name,version"]
        stdout: StdioCollector {
            onStreamFinished: flatpakProc.outText = text
        }
        stderr: StdioCollector {
            onStreamFinished: flatpakProc.errText = text
        }
        onExited: exitCode => {
            if (exitCode === 0) {
                root._flatpakTmp = root._parseFlatpakLines(outText);
            } else {
                const msg = errText.trim();
                root._errors.push(msg ? qsTr("Flatpak check failed: %1").arg(msg) : qsTr("Flatpak check failed (exit %1)").arg(exitCode));
            }
            outText = "";
            errText = "";
            root._finishCheck();
        }
    }

    Process {
        id: updateProc

        onExited: () => {
            root.updating = false;
            root.check(true);
        }
    }
}
