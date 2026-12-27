pragma Singleton

import QtQuick

QtObject {
    id: root

    readonly property list<var> pages: [
        // Appearance
        {
            label: qsTr("Wallpaper & style"),
            icon: "palette",
            description: qsTr("Wallpaper, fonts, colours"),
            category: "appearance",
            keywords: "wallpaper backgrounds wallhaven wallpaper engine video animated hardware decoder vaapi vdpau cuda vulkan drm recolor colour color scheme variant smart colour scheme theme dark theme bezel mode pitch black islands transparency blur borders rounding corner radius desktop clock visualiser visualizer random switcher"
        },
        {
            label: qsTr("Background elements"),
            icon: "wallpaper",
            description: qsTr("Clock, lyrics, visualiser, shimeji"),
            category: "appearance",
            keywords: "desktop clock lyrics visualiser visualizer shimeji pets characters overlay auto-hide fullscreen tiled invert colors background opacity blur shadow position scale bars rounding spacing"
        },
        {
            label: qsTr("Shell Tokens"),
            icon: "tune",
            description: qsTr("Modify interface spacing, rounding, and sizing"),
            category: "appearance",
            developerOnly: true,
            keywords: "tokens rounding spacing corner padding font sizes monospace bar dashboard sizes widgets window lock screen sizes aspect ratio shell elements launcher grid notifications osd volume sliders sidebar utilities drawer toast popup"
        },

        // Connectivity
        // TODO
        // {
        //     label: qsTr("Display"),
        //     icon: "monitor",
        //     description: qsTr("Output configuration"),
        //     category: "connectivity"
        // },
        {
            label: qsTr("Network"),
            icon: "wifi",
            description: qsTr("Wi-Fi, ethernet, VPN"),
            category: "connectivity",
            keywords: "wifi wi-fi wireless ethernet lan vpn wireguard warp tailscale netbird hotspot access point ssid password security wpa dhcp dns ipv4 cidr gateway mac address ping saved networks hidden network"
        },
        {
            label: qsTr("Connected devices"),
            icon: "devices_other",
            description: qsTr("Bluetooth, pairing"),
            category: "connectivity",
            noFill: true,
            keywords: "bluetooth devices pairing pair discoverable pairable trusted reconnect forget blocked wake battery address"
        },
        {
            label: qsTr("Audio"),
            icon: "volume_up",
            description: qsTr("App volumes, sound devices"),
            category: "connectivity",
            keywords: "audio sound output input volume mute app volumes sound effects sfx notification volume camera click charging lock unlock low battery screen record notification silencing"
        },

        // System
        {
            label: qsTr("Updates"),
            icon: "update",
            description: qsTr("System updates"),
            category: "system",
            keywords: "updates system update packages"
        },
        {
            label: qsTr("Plugins"),
            icon: "extension",
            description: qsTr("Manage plugins"),
            category: "system",
            keywords: "plugins extensions install remove browse enable"
        },

        // Shell
        {
            label: qsTr("Panels"),
            icon: "dock_to_bottom",
            description: qsTr("Dashboard, taskbar, launcher, sidebar"),
            category: "shell",
            keywords: "panels dashboard taskbar bar dock launcher sidebar utilities drawer osd on-screen display overview taskview workspaces scratchpads active window tray status icons clock github spotify visualizer music volume brightness scroll actions persistent hover drag threshold pinned apps vim keybinds fuzzy search clipboard ai assistant arch news keep awake screen recorder quick toggles game mode do not disturb dnd vpn quick share bad apple pip"
        },
        {
            label: qsTr("Apps"),
            icon: "apps",
            description: qsTr("Default apps, favourites, hidden apps"),
            category: "shell",
            keywords: "apps applications default terminal audio media playback file manager all apps favourites favorites hidden app id command"
        },
        {
            label: qsTr("Hyprland"),
            icon: "layers",
            description: qsTr("Window manager configuration"),
            category: "shell",
            keywords: "hyprland window manager variables keybinds shortcuts user config terminal browser editor file explorer touchpad scroll factor gestures swipe blur xray shadow gaps rounding border size opacity cursor theme volume step workspace move resize fullscreen floating pin pip special workspace lock screen"
        },
        {
            label: qsTr("Services"),
            icon: "build",
            description: qsTr("Poll intervals, lyrics backend"),
            category: "shell",
            keywords: "services notifications toasts timeout fullscreen game mode auto-enable target windows regex hyprland overrides animations blur gaps shadows transparency discord rich presence arpc vesktop steamgriddb steam pip picture in picture quick share polling media refresh system stats cpu gpu wifi rescan lyrics backend lrclib netease default player volume step brightness step max volume"
        },
        {
            label: qsTr("Language & region"),
            icon: "globe",
            description: qsTr("UI language, weather location, display units"),
            category: "shell",
            keywords: "language locale region weather location units temperature celsius fahrenheit cpu gpu time date clock format 24-hour 12-hour"
        },

        // Hybrid
        {
            label: qsTr("Hybrid"),
            icon: "merge",
            description: qsTr("Features imported from each fork, and which one wins"),
            category: "hybrid",
            keywords: "hybrid midnight preset dock overview launcher clipboard history emoji picker window switcher keybind viewer video wallpapers wallhaven floating lyrics theme packs lock screen confirm power actions hotspot bluetooth pairing agent shimeji bad apple dino game"
        },

        // Power & idle
        {
            label: qsTr("Power & idle"),
            icon: "power_settings_new",
            description: qsTr("Idle timeouts, sleep and screen-off behaviour"),
            category: "shell",
            keywords: "power idle battery critical hibernate level sleep suspend inhibit audio plugged in ac power lock before sleep inactivity timeout lock screen timeout display turn-off dpms"
        },

        // About
        {
            label: qsTr("About"),
            icon: "info",
            description: qsTr("System information, credits"),
            category: "about",
            keywords: "about system info hostname device distro kernel firmware software shell cli quickshell plugins midnight"
        },
    ]
}
