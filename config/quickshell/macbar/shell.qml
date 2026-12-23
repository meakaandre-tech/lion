// macbar — a small macOS-style menu bar with real dropdown menus, in Catppuccin Mocha. Run: qs -c macbar
//
//  left:  logo menu (About, Software Update, Sleep/Restart/Shut Down, Lock, Log Out) · active app menu · Window menu · workspaces
//  right: battery · Wi-Fi · Bluetooth · Spotlight (rofi) · Control Center · clock (calendar)
//
// Kept light: no background services, Wi-Fi/Bluetooth are read with nmcli/bluetoothctl every few seconds,
// network/device lists only load while their menu is open.
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland
import Quickshell.Services.UPower
import Quickshell.Services.Pipewire
import Quickshell.Services.Mpris

ShellRoot {
    id: root

    // ── Catppuccin Mocha ──
    readonly property color base: "#1e1e2e"
    readonly property color mantle: "#181825"
    readonly property color surface0: "#313244"
    readonly property color surface1: "#45475a"
    readonly property color surface2: "#585b70"
    readonly property color overlay1: "#7f849c"
    readonly property color subtext0: "#a6adc8"
    readonly property color textC: "#cdd6f4"
    readonly property color mauve: "#cba6f7"
    readonly property color blue: "#89b4fa"
    readonly property color green: "#a6e3a1"
    readonly property color peach: "#fab387"
    readonly property color red: "#f38ba8"
    readonly property color sapphire: "#74c7ec"
    readonly property color lavender: "#b4befe"
    readonly property color crust: "#11111b"
    readonly property color yellow: "#f9e2af"
    readonly property string font: "Inter"
    readonly property string icons: "JetBrainsMono Nerd Font"
    readonly property int barH: 28

    // ── which menu is open, and where ──
    property string openMenu: ""
    property var menuScreen: null
    property real menuX: 0
    function toggle(name, item, screen) {
        if (openMenu === name) { openMenu = ""; return; }
        menuX = item.mapToItem(null, 0, 0).x;
        menuScreen = screen;
        openMenu = name;
        if (name === "wifi") wifiList.running = true;
        if (name === "bt") btList.running = true;
        if (name === "cc") { brightRead.running = true; dndRead.running = true; }
    }
    function close() { openMenu = ""; }
    function sh(cmd) { Quickshell.execDetached(["sh", "-c", cmd]); }
    function hypr(lua) { Quickshell.execDetached(["hyprctl", "dispatch", lua]); }

    // ── active app ──
    readonly property var activeTl: ToplevelManager.activeToplevel
    readonly property string appId: activeTl ? (activeTl.appId || "") : ""
    readonly property string appName: {
        var a = appId;
        if (a === "") return "Desktop";
        var names = { "foot": "Terminal", "footclient": "Terminal", "thunar": "Files", "Thunar": "Files",
                      "steam": "Steam", "firefox": "Firefox", "org.pulseaudio.pavucontrol": "Sound",
                      "blueman-manager": "Bluetooth", "btop": "Activity Monitor" };
        if (names[a]) return names[a];
        var parts = a.split(".");
        var n = parts[parts.length - 1];
        return n.charAt(0).toUpperCase() + n.slice(1);
    }

    // ── battery ──
    readonly property var bat: UPower.displayDevice
    readonly property bool hasBattery: bat !== null && bat !== undefined && bat.isPresent
    readonly property int batPct: hasBattery ? Math.round(bat.percentage <= 1.0 ? bat.percentage * 100 : bat.percentage) : 0
    readonly property bool charging: hasBattery && (bat.state === UPowerDeviceState.Charging || bat.state === UPowerDeviceState.FullyCharged)
    function batIcon() {
        if (charging) return "󰂄";
        var i = ["󰂎", "󰁺", "󰁻", "󰁼", "󰁽", "󰁾", "󰁿", "󰂀", "󰂁", "󰂂", "󰁹"];
        return i[Math.min(10, Math.floor(batPct / 10))];
    }
    function timeText() {
        if (!hasBattery) return "";
        var s = charging ? bat.timeToFull : bat.timeToEmpty;
        if (!s || s <= 0) return charging ? "Calculating…" : "";
        var h = Math.floor(s / 3600), m = Math.round((s % 3600) / 60);
        return (h > 0 ? h + " h " : "") + m + " min " + (charging ? "until full" : "remaining");
    }

    // ── sound ──
    readonly property var sink: Pipewire.defaultAudioSink
    PwObjectTracker { objects: [root.sink] }
    readonly property real volume: (sink && sink.audio) ? sink.audio.volume : 0
    readonly property bool muted: (sink && sink.audio) ? sink.audio.muted : false

    // ── media ──
    readonly property var player: {
        var ps = Mpris.players.values, best = null;
        for (var i = 0; i < ps.length; i++) { if (ps[i].isPlaying) return ps[i]; if (!best) best = ps[i]; }
        return best;
    }

    // ── Wi-Fi (nmcli) ──
    property bool wifiOn: true
    property string wifiSsid: ""
    property int wifiSignal: 0
    property var wifiNets: []
    Process {
        id: wifiRead
        command: ["sh", "-c", "nmcli -t -f WIFI radio; nmcli -t -f ACTIVE,SIGNAL,SSID dev wifi list --rescan no 2>/dev/null | grep '^yes' | head -1"]
        stdout: StdioCollector {
            onStreamFinished: {
                var l = text.trim().split("\n");
                root.wifiOn = (l[0] || "") === "enabled";
                var a = (l[1] || "").split(":");
                root.wifiSsid = a.length > 2 ? a.slice(2).join(":") : "";
                root.wifiSignal = a.length > 1 ? parseInt(a[1]) || 0 : 0;
            }
        }
    }
    Process {
        id: wifiList
        command: ["sh", "-c", "nmcli -t -f IN-USE,SIGNAL,SECURITY,SSID dev wifi list --rescan auto 2>/dev/null"]
        stdout: StdioCollector {
            onStreamFinished: {
                var seen = {}, out = [];
                text.trim().split("\n").forEach(function (ln) {
                    var p = ln.split(":");
                    if (p.length < 4) return;
                    var ssid = p.slice(3).join(":").replace(/\\:/g, ":");
                    if (ssid === "" || seen[ssid]) return;
                    seen[ssid] = true;
                    out.push({ active: p[0] === "*", signal: parseInt(p[1]) || 0, secure: p[2] !== "" && p[2] !== "--", ssid: ssid });
                });
                out.sort(function (a, b) { return (b.active - a.active) || (b.signal - a.signal); });
                root.wifiNets = out.slice(0, 10);
            }
        }
    }
    function wifiIcon() {
        if (!wifiOn) return "󰤮";
        if (wifiSsid === "") return "󰤯";
        return wifiSignal > 75 ? "󰤨" : wifiSignal > 50 ? "󰤥" : wifiSignal > 25 ? "󰤢" : "󰤟";
    }

    // ── Bluetooth (bluetoothctl) ──
    property bool btOn: false
    property int btConnected: 0
    property var btDevices: []
    Process {
        id: btRead
        command: ["sh", "-c", "bluetoothctl show 2>/dev/null | grep -q 'Powered: yes' && echo on || echo off; bluetoothctl devices Connected 2>/dev/null | wc -l"]
        stdout: StdioCollector {
            onStreamFinished: { var l = text.trim().split("\n"); root.btOn = l[0] === "on"; root.btConnected = parseInt(l[1]) || 0; }
        }
    }
    Process {
        id: btList
        command: ["sh", "-c", "c=$(bluetoothctl devices Connected 2>/dev/null); bluetoothctl devices Paired 2>/dev/null | while read -r _ mac name; do case \"$c\" in *\"$mac\"*) s=1;; *) s=0;; esac; echo \"$s|$mac|$name\"; done"]
        stdout: StdioCollector {
            onStreamFinished: {
                var out = [];
                text.trim().split("\n").forEach(function (ln) {
                    var p = ln.split("|");
                    if (p.length >= 3) out.push({ connected: p[0] === "1", mac: p[1], name: p.slice(2).join("|") });
                });
                root.btDevices = out;
            }
        }
    }

    // ── brightness / do not disturb (read when Control Center opens) ──
    property real brightness: 0.5
    property bool dnd: false
    Process {
        id: brightRead
        command: ["sh", "-c", "echo $(brightnessctl get) $(brightnessctl max)"]
        stdout: StdioCollector { onStreamFinished: { var p = text.trim().split(" "); if (p.length === 2 && +p[1] > 0) root.brightness = +p[0] / +p[1]; } }
    }
    Process {
        id: dndRead
        command: ["sh", "-c", "makoctl mode 2>/dev/null"]
        stdout: StdioCollector { onStreamFinished: root.dnd = text.indexOf("do-not-disturb") >= 0 }
    }

    Timer {   // status refresh, cheap
        interval: 5000; running: true; repeat: true; triggeredOnStart: true
        onTriggered: { wifiRead.running = true; btRead.running = true; }
    }
    property var now: new Date()
    Timer { interval: 1000; running: true; repeat: true; onTriggered: root.now = new Date() }

    // ════════════════════════════ components ════════════════════════════

    // a clickable item in the bar (text or icon) with the macOS rounded highlight
    component BarButton: Rectangle {
        id: bb
        property string label: ""
        property bool iconFont: false
        property bool bold: false
        property string menu: ""
        property var screen: null
        property real fontSize: iconFont ? 15 : 13
        property color tint: root.textC
        signal clicked()
        implicitWidth: t.implicitWidth + 18
        height: root.barH - 6
        anchors.verticalCenter: parent ? parent.verticalCenter : undefined
        radius: 5
        color: (menu !== "" && root.openMenu === menu && root.menuScreen === screen) ? root.surface1 : ma.containsMouse ? root.surface0 : "transparent"
        Text {
            id: t
            anchors.centerIn: parent
            text: bb.label
            color: bb.tint
            font.family: bb.iconFont ? root.icons : root.font
            font.pixelSize: bb.fontSize
            font.weight: bb.bold ? Font.Bold : Font.Medium
        }
        MouseArea {
            id: ma
            anchors.fill: parent
            hoverEnabled: true
            onClicked: { if (bb.menu !== "") root.toggle(bb.menu, bb, bb.screen); else bb.clicked(); }
        }
    }

    // dropdown panel and its rows
    component MenuPanel: Rectangle {
        default property alias content: col.data
        property real menuWidth: 240
        width: menuWidth
        height: col.implicitHeight + 12
        radius: 10
        color: root.mantle
        border.width: 1
        border.color: root.surface1
        MouseArea { anchors.fill: parent }          // clicks on the panel don't close it
        Column { id: col; x: 6; y: 6; width: parent.width - 12; spacing: 0 }
    }
    component MenuItem: Rectangle {
        id: mi
        property string label: ""
        property string hint: ""
        property bool usable: true
        property bool checked: false
        property bool keepOpen: false
        signal triggered()
        width: parent ? parent.width : 200
        height: 26
        radius: 5
        color: mma.containsMouse && usable ? root.mauve : "transparent"
        Text {
            x: 22; anchors.verticalCenter: parent.verticalCenter
            width: parent.width - 30 - h.implicitWidth; elide: Text.ElideRight
            text: mi.label
            color: !mi.usable ? root.overlay1 : mma.containsMouse ? root.base : root.textC
            font.family: root.font; font.pixelSize: 13
        }
        Text {
            visible: mi.checked; x: 7; anchors.verticalCenter: parent.verticalCenter
            text: "✓"; color: mma.containsMouse ? root.base : root.textC; font.pixelSize: 12
        }
        Text {
            id: h
            anchors { right: parent.right; rightMargin: 10; verticalCenter: parent.verticalCenter }
            text: mi.hint; color: mma.containsMouse && mi.usable ? root.base : root.overlay1
            font.family: root.font; font.pixelSize: 12
        }
        MouseArea {
            id: mma; anchors.fill: parent; hoverEnabled: true
            onClicked: if (mi.usable) { if (!mi.keepOpen) root.close(); mi.triggered(); }
        }
    }
    component MenuHeader: Text {
        width: parent ? parent.width : 200
        height: 24; leftPadding: 10; verticalAlignment: Text.AlignVCenter
        color: root.subtext0; font.family: root.font; font.pixelSize: 12; font.weight: Font.DemiBold
    }
    component MenuSep: Item {
        width: parent ? parent.width : 200; height: 9
        Rectangle { x: 8; width: parent.width - 16; height: 1; anchors.verticalCenter: parent.verticalCenter; color: root.surface1 }
    }
    component Switch: Rectangle {
        id: sw
        property bool on: false
        signal toggled()
        width: 32; height: 18; radius: 9
        color: on ? root.mauve : root.surface2
        Rectangle { width: 14; height: 14; radius: 7; y: 2; x: sw.on ? 16 : 2; color: "white"; Behavior on x { NumberAnimation { duration: 120 } } }
        MouseArea { anchors.fill: parent; onClicked: sw.toggled() }
    }
    component Slider: Item {
        id: sl
        property real value: 0
        property string icon: ""
        signal moved(real v)
        width: parent ? parent.width : 200; height: 26
        Rectangle {
            id: track; anchors.fill: parent; radius: 13; color: root.surface0
            Rectangle { width: Math.max(26, track.width * Math.max(0, Math.min(1, sl.value))); height: parent.height; radius: 13; color: root.lavender }
            Text { x: 8; anchors.verticalCenter: parent.verticalCenter; text: sl.icon; color: root.base; font.family: root.icons; font.pixelSize: 14 }
        }
        MouseArea {
            anchors.fill: parent
            function set(mx) { var v = Math.max(0, Math.min(1, mx / width)); sl.moved(v); }
            onPressed: mouse => set(mouse.x)
            onPositionChanged: mouse => { if (pressed) set(mouse.x); }
        }
    }
    component Tile: Rectangle {
        id: tl
        property string icon: ""
        property string title: ""
        property string sub: ""
        property bool on: false
        signal clicked()
        width: (parent ? parent.width : 300) / 2 - 4; height: 52; radius: 12
        color: root.surface0
        Rectangle {
            id: dot; x: 10; anchors.verticalCenter: parent.verticalCenter
            width: 32; height: 32; radius: 16; color: tl.on ? root.mauve : root.surface2
            Text { anchors.centerIn: parent; text: tl.icon; font.family: root.icons; font.pixelSize: 16; color: tl.on ? root.base : root.textC }
        }
        Column {
            anchors { left: dot.right; leftMargin: 9; right: parent.right; rightMargin: 6; verticalCenter: parent.verticalCenter }
            Text { width: parent.width; elide: Text.ElideRight; text: tl.title; color: root.textC; font.family: root.font; font.pixelSize: 12; font.weight: Font.DemiBold }
            Text { width: parent.width; elide: Text.ElideRight; text: tl.sub; color: root.subtext0; font.family: root.font; font.pixelSize: 11; visible: text !== "" }
        }
        MouseArea { anchors.fill: parent; onClicked: tl.clicked() }
    }

    // ════════════════════════════ the bar ════════════════════════════
    Variants {
        model: Quickshell.screens
        PanelWindow {
            id: bar
            required property var modelData
            screen: modelData
            anchors { top: true; left: true; right: true }
            implicitHeight: root.barH
            color: "transparent"
            WlrLayershell.namespace: "macbar"
            WlrLayershell.layer: WlrLayer.Top

            Rectangle {
                anchors.fill: parent
                color: root.mantle
                Rectangle { anchors { left: parent.left; right: parent.right; bottom: parent.bottom } height: 1; color: root.surface0 }
            }

            Row {   // left
                anchors { left: parent.left; leftMargin: 8; top: parent.top; bottom: parent.bottom }
                spacing: 2
                BarButton { label: "󰣇"; iconFont: true; fontSize: 17; tint: root.blue; menu: "logo"; screen: bar.modelData }
                BarButton { label: root.appName; bold: true; menu: "app"; screen: bar.modelData }
                BarButton { label: "Window"; menu: "window"; screen: bar.modelData; visible: root.appId !== "" }
                BarButton { label: "Go"; menu: "go"; screen: bar.modelData }
            }

            Row {   // centred workspace numbers: only the current one (mauve) and ones with windows in them
                anchors.centerIn: parent
                spacing: 4
                Repeater {
                    // Hyprland removes a workspace once it's empty and you leave it, so the existing ones are exactly these
                    model: {
                        var ids = Hyprland.workspaces.values.map(w => w.id).filter(id => id > 0);
                        if (Hyprland.focusedWorkspace && Hyprland.focusedWorkspace.id > 0 && ids.indexOf(Hyprland.focusedWorkspace.id) < 0)
                            ids.push(Hyprland.focusedWorkspace.id);
                        return ids.sort((x, y) => x - y);
                    }
                    delegate: Rectangle {
                        required property int modelData
                        readonly property bool current: Hyprland.focusedWorkspace !== null && Hyprland.focusedWorkspace.id === modelData
                            width: 22; height: 18; radius: 5
                        color: current ? root.mauve : wsMa.containsMouse ? root.surface1 : root.surface0
                        Text {
                            anchors.centerIn: parent
                            text: parent.modelData
                            color: parent.current ? root.base : root.textC
                            font.family: root.font; font.pixelSize: 11; font.weight: Font.Bold
                        }
                        MouseArea { id: wsMa; anchors.fill: parent; hoverEnabled: true
                                    onClicked: root.hypr("hl.dsp.focus({ workspace = " + parent.modelData + " })") }
                    }
                }
            }

            Row {   // right
                anchors { right: parent.right; rightMargin: 8; top: parent.top; bottom: parent.bottom }
                spacing: 2
                BarButton {
                    visible: root.hasBattery
                    label: root.batPct + "%  " + root.batIcon(); iconFont: true; fontSize: 13; menu: "battery"; screen: bar.modelData
                    tint: root.charging ? root.green : root.batPct <= 12 ? root.red : root.batPct <= 25 ? root.peach : root.green
                }
                BarButton { label: root.wifiIcon(); iconFont: true; tint: root.wifiOn && root.wifiSsid !== "" ? root.blue : root.overlay1; menu: "wifi"; screen: bar.modelData }
                BarButton { label: root.btOn ? (root.btConnected > 0 ? "󰂱" : "󰂯") : "󰂲"; iconFont: true; tint: root.btOn ? root.sapphire : root.overlay1; menu: "bt"; screen: bar.modelData }
                BarButton { label: "󰍉"; iconFont: true; tint: root.textC; onClicked: root.sh("rofi -show drun") }
                BarButton { label: "󰕮"; iconFont: true; tint: root.mauve; menu: "cc"; screen: bar.modelData }
                BarButton { label: Qt.formatDateTime(root.now, "ddd d MMM  h:mm AP"); tint: root.lavender; bold: true; menu: "clock"; screen: bar.modelData }
            }
        }
    }

    // ════════════════════════════ dropdowns ════════════════════════════
    // One see-through full-screen layer while a menu is open: clicking anywhere outside closes it.
    Variants {
        model: Quickshell.screens
        PanelWindow {
            id: ov
            required property var modelData
            screen: modelData
            visible: root.openMenu !== "" && root.menuScreen === modelData
            anchors { top: true; bottom: true; left: true; right: true }
            exclusionMode: ExclusionMode.Ignore
            color: "transparent"
            WlrLayershell.namespace: "macbar-menu"
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.keyboardFocus: visible ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None

            MouseArea { anchors.fill: parent; onClicked: root.close() }
            Shortcut { sequence: "Escape"; onActivated: root.close() }

            Loader {
                id: menuLoader
                y: root.barH + 2
                x: Math.max(6, Math.min(root.menuX, ov.width - (item ? item.width : 0) - 6))
                sourceComponent: ({ logo: logoMenu, app: appMenu, window: windowMenu, go: goMenu, battery: batteryMenu,
                                    wifi: wifiMenu, bt: btMenu, cc: ccMenu, clock: clockMenu })[root.openMenu] || null
            }
        }
    }

    Component {
        id: logoMenu
        MenuPanel {
            MenuItem { label: "About This Computer"; onTriggered: root.sh("footclient -e sh -c 'fastfetch 2>/dev/null || (uname -a; cat /etc/os-release); echo; read -p \"Press Enter to close\" x'") }
            MenuSep {}
            MenuItem { label: "Update Lion…"; onTriggered: root.sh("sh ~/.config/hypr/scripts/update-lion.sh") }
            MenuItem { label: "Software Update…"; onTriggered: root.sh("footclient -e sh -c 'sudo pacman -Syu; read -p \"Done. Press Enter to close\" x'") }
            MenuItem { label: "Settings Folder…"; onTriggered: root.sh("thunar ~/.config/hypr") }
            MenuSep {}
            MenuItem { label: "Force Quit…"; hint: "btop"; onTriggered: root.sh("footclient -e btop") }
            MenuSep {}
            MenuItem { label: "Sleep"; onTriggered: root.sh("systemctl suspend") }
            MenuItem { label: "Restart…"; onTriggered: root.sh("systemctl reboot") }
            MenuItem { label: "Shut Down…"; onTriggered: root.sh("systemctl poweroff") }
            MenuSep {}
            MenuItem { label: "Lock Screen"; hint: "Super L"; onTriggered: root.sh("loginctl lock-session") }
            MenuItem { label: "Log Out"; hint: "Super ⇧ E"; onTriggered: root.hypr("hl.dsp.exit()") }
        }
    }
    Component {
        id: appMenu
        MenuPanel {
            MenuItem { label: "Open Apps…"; hint: "Super Space"; onTriggered: root.sh("rofi -show drun") }
            MenuItem { label: "Switch Window…"; onTriggered: root.sh("rofi -show window") }
            MenuSep {}
            MenuItem { label: "New Terminal"; hint: "Super ↵"; onTriggered: root.sh("footclient") }
            MenuItem { label: "New Files Window"; hint: "Super E"; onTriggered: root.sh("thunar") }
            MenuSep {}
            MenuItem { label: "Hide " + root.appName; usable: root.appId !== ""; hint: "Super ⇧ S"; onTriggered: root.hypr("hl.dsp.window.move({ workspace = \"special:scratch\" })") }
            MenuItem { label: "Quit " + root.appName; usable: root.appId !== ""; hint: "Super Q"; onTriggered: root.hypr("hl.dsp.window.close()") }
        }
    }
    Component {
        id: windowMenu
        MenuPanel {
            MenuItem { label: "Float / Tile"; hint: "Super V"; onTriggered: root.hypr("hl.dsp.window.float({ action = \"toggle\" })") }
            MenuItem { label: "Zoom"; hint: "Super F"; onTriggered: root.hypr("hl.dsp.window.fullscreen({ mode = \"maximized\", action = \"toggle\" })") }
            MenuItem { label: "Enter Full Screen"; hint: "Super ⇧ F"; onTriggered: root.hypr("hl.dsp.window.fullscreen({ mode = \"fullscreen\", action = \"toggle\" })") }
            MenuSep {}
            MenuHeader { text: "Move to Workspace" }
            Repeater {
                model: 5
                MenuItem { required property int index; label: "Workspace " + (index + 1); hint: "Super ⇧ " + (index + 1)
                           onTriggered: root.hypr("hl.dsp.window.move({ workspace = " + (index + 1) + " })") }
            }
            MenuSep {}
            MenuItem { label: "Close Window"; hint: "Super Q"; onTriggered: root.hypr("hl.dsp.window.close()") }
        }
    }
    Component {
        id: goMenu
        MenuPanel {
            MenuItem { label: "Home"; onTriggered: root.sh("thunar ~") }
            MenuItem { label: "Downloads"; onTriggered: root.sh("thunar ~/Downloads") }
            MenuItem { label: "Pictures"; onTriggered: root.sh("thunar ~/Pictures") }
            MenuItem { label: "Screenshots"; onTriggered: root.sh("mkdir -p ~/Pictures/Screenshots; thunar ~/Pictures/Screenshots") }
            MenuSep {}
            MenuHeader { text: "Workspaces" }
            Repeater {
                model: 5
                MenuItem { required property int index; label: "Workspace " + (index + 1); hint: "Super " + (index + 1)
                           checked: Hyprland.focusedWorkspace && Hyprland.focusedWorkspace.id === index + 1
                           onTriggered: root.hypr("hl.dsp.focus({ workspace = " + (index + 1) + " })") }
            }
        }
    }
    Component {
        id: batteryMenu
        MenuPanel {
            menuWidth: 260
            MenuHeader { text: "Battery  " + root.batPct + "%" }
            MenuItem { label: "Power Source: " + (root.charging ? "Power Adapter" : "Battery"); usable: false }
            MenuItem { label: root.timeText(); usable: false; visible: root.timeText() !== "" }
            MenuSep {}
            MenuHeader { text: "Power Mode" }
            MenuItem { label: "Low Power"; onTriggered: root.sh("powerprofilesctl set power-saver") }
            MenuItem { label: "Balanced"; onTriggered: root.sh("powerprofilesctl set balanced") }
            MenuItem { label: "High Performance"; onTriggered: root.sh("powerprofilesctl set performance") }
            MenuSep {}
            MenuItem { label: "Gaming Mode"; hint: "Super G"; onTriggered: root.sh("sh ~/.config/hypr/scripts/gamemode.sh") }
        }
    }
    Component {
        id: wifiMenu
        MenuPanel {
            menuWidth: 280
            Item {
                width: parent.width; height: 30
                Text { x: 10; anchors.verticalCenter: parent.verticalCenter; text: "Wi-Fi"; color: root.textC; font.family: root.font; font.pixelSize: 13; font.weight: Font.DemiBold }
                Switch {
                    anchors { right: parent.right; rightMargin: 8; verticalCenter: parent.verticalCenter }
                    on: root.wifiOn
                    onToggled: { root.wifiOn = !root.wifiOn; root.sh("nmcli radio wifi " + (root.wifiOn ? "on" : "off")); }
                }
            }
            MenuSep {}
            MenuHeader { text: root.wifiNets.length ? "Networks" : (root.wifiOn ? "Looking for networks…" : "Wi-Fi is off") }
            Repeater {
                model: root.wifiNets
                MenuItem {
                    required property var modelData
                    label: modelData.ssid
                    checked: modelData.active
                    hint: (modelData.secure ? "󰌾  " : "") + (modelData.signal > 66 ? "󰤨" : modelData.signal > 33 ? "󰤥" : "󰤟")
                    // known network: just connect; new open one: connect; new locked one: nmtui asks for the password
                    onTriggered: Quickshell.execDetached(["sh", "-c", "nmcli con up id \"$1\" >/dev/null 2>&1 || nmcli dev wifi connect \"$1\" >/dev/null 2>&1 || footclient -e nmtui", "sh", modelData.ssid])
                }
            }
            MenuSep {}
            MenuItem { label: "Wi-Fi Settings…"; onTriggered: root.sh("footclient -e nmtui") }
        }
    }
    Component {
        id: btMenu
        MenuPanel {
            menuWidth: 270
            Item {
                width: parent.width; height: 30
                Text { x: 10; anchors.verticalCenter: parent.verticalCenter; text: "Bluetooth"; color: root.textC; font.family: root.font; font.pixelSize: 13; font.weight: Font.DemiBold }
                Switch {
                    anchors { right: parent.right; rightMargin: 8; verticalCenter: parent.verticalCenter }
                    on: root.btOn
                    onToggled: { root.btOn = !root.btOn; root.sh("bluetoothctl power " + (root.btOn ? "on" : "off")); }
                }
            }
            MenuSep {}
            MenuHeader { text: root.btDevices.length ? "Devices" : "No paired devices" }
            Repeater {
                model: root.btDevices
                MenuItem {
                    required property var modelData
                    label: modelData.name
                    checked: modelData.connected
                    hint: modelData.connected ? "Connected" : ""
                    onTriggered: Quickshell.execDetached(["bluetoothctl", modelData.connected ? "disconnect" : "connect", modelData.mac])
                }
            }
            MenuSep {}
            MenuItem { label: "Bluetooth Settings…"; onTriggered: root.sh("blueman-manager") }
        }
    }
    Component {
        id: ccMenu
        MenuPanel {
            menuWidth: 320
            Item { width: parent.width; height: 4 }
            Flow {
                width: parent.width; spacing: 8
                Tile { icon: root.wifiIcon(); title: "Wi-Fi"; sub: root.wifiOn ? (root.wifiSsid || "Not connected") : "Off"; on: root.wifiOn
                       onClicked: { root.wifiOn = !root.wifiOn; root.sh("nmcli radio wifi " + (root.wifiOn ? "on" : "off")); } }
                Tile { icon: "󰂯"; title: "Bluetooth"; sub: root.btOn ? (root.btConnected > 0 ? root.btConnected + " connected" : "On") : "Off"; on: root.btOn
                       onClicked: { root.btOn = !root.btOn; root.sh("bluetoothctl power " + (root.btOn ? "on" : "off")); } }
                Tile { icon: "󰂛"; title: "Do Not Disturb"; sub: root.dnd ? "On" : "Off"; on: root.dnd
                       onClicked: { root.dnd = !root.dnd; root.sh("makoctl mode -t do-not-disturb"); } }
                Tile { icon: "󰊴"; title: "Gaming Mode"; sub: "Super G"; on: false
                       onClicked: { root.close(); root.sh("sh ~/.config/hypr/scripts/gamemode.sh"); } }
            }
            Item { width: parent.width; height: 10 }
            MenuHeader { text: "Display" }
            Item {
                width: parent.width; height: 30
                Slider { x: 4; width: parent.width - 8; icon: "󰃠"; value: root.brightness
                         onMoved: v => { root.brightness = Math.max(0.03, v); root.sh("brightnessctl -q set " + Math.round(Math.max(0.03, v) * 100) + "%"); } }
            }
            MenuHeader { text: "Sound" }
            Item {
                width: parent.width; height: 30
                Slider { x: 4; width: parent.width - 8; icon: root.muted ? "󰝟" : "󰕾"; value: root.volume
                         onMoved: v => { if (root.sink && root.sink.audio) { root.sink.audio.muted = false; root.sink.audio.volume = v; } } }
            }
            Item {
                visible: root.player !== null
                width: parent.width; height: visible ? 58 : 0
                Rectangle {
                    x: 4; y: 6; width: parent.width - 8; height: 48; radius: 12; color: root.surface0
                    Column {
                        anchors { left: parent.left; leftMargin: 12; right: ctl.left; rightMargin: 8; verticalCenter: parent.verticalCenter }
                        Text { width: parent.width; elide: Text.ElideRight; text: root.player ? (root.player.trackTitle || "Not playing") : ""; color: root.textC; font.family: root.font; font.pixelSize: 12; font.weight: Font.DemiBold }
                        Text { width: parent.width; elide: Text.ElideRight; text: root.player ? (root.player.trackArtist || root.player.identity || "") : ""; color: root.subtext0; font.family: root.font; font.pixelSize: 11 }
                    }
                    Row {
                        id: ctl
                        anchors { right: parent.right; rightMargin: 10; verticalCenter: parent.verticalCenter }
                        spacing: 12
                        Text { text: "󰒮"; color: root.textC; font.family: root.icons; font.pixelSize: 16
                               MouseArea { anchors.fill: parent; onClicked: if (root.player) root.player.previous() } }
                        Text { text: root.player && root.player.isPlaying ? "󰏤" : "󰐊"; color: root.textC; font.family: root.icons; font.pixelSize: 18
                               MouseArea { anchors.fill: parent; onClicked: if (root.player) root.player.togglePlaying() } }
                        Text { text: "󰒭"; color: root.textC; font.family: root.icons; font.pixelSize: 16
                               MouseArea { anchors.fill: parent; onClicked: if (root.player) root.player.next() } }
                    }
                }
            }
            Item { width: parent.width; height: 4 }
        }
    }
    Component {
        id: clockMenu
        MenuPanel {
            id: cal
            menuWidth: 260
            readonly property var d: root.now
            readonly property int year: d.getFullYear()
            readonly property int month: d.getMonth()
            readonly property int firstDow: (new Date(year, month, 1).getDay() + 6) % 7       // Monday first
            readonly property int days: new Date(year, month + 1, 0).getDate()
            MenuHeader { text: Qt.formatDateTime(cal.d, "dddd d MMMM yyyy"); color: root.textC }
            Grid {
                columns: 7; spacing: 0; leftPadding: 4
                Repeater {
                    model: ["M", "T", "W", "T", "F", "S", "S"]
                    Text { required property string modelData; width: 34; height: 22; text: modelData; horizontalAlignment: Text.AlignHCenter
                           verticalAlignment: Text.AlignVCenter; color: root.overlay1; font.family: root.font; font.pixelSize: 11 }
                }
                Repeater {
                    model: cal.firstDow + cal.days
                    Item {
                        required property int index
                        readonly property int day: index - cal.firstDow + 1
                        width: 34; height: 28
                        Rectangle { anchors.centerIn: parent; width: 24; height: 24; radius: 12; color: root.red; visible: parent.day === cal.d.getDate() }
                        Text { anchors.centerIn: parent; text: parent.day > 0 ? parent.day : ""; color: parent.day === cal.d.getDate() ? root.base : root.textC
                               font.family: root.font; font.pixelSize: 12 }
                    }
                }
            }
            Item { width: parent.width; height: 4 }
        }
    }

    // ════════════════════════════ volume / brightness popup ════════════════════════════
    // Apple's classic square: lower middle of the screen, big icon, 16 blocks, fades out.
    // Volume shows by itself when it changes; brightness keys call:  qs -c macbar ipc call osd brightness
    property string osdKind: "volume"
    property real osdValue: 0
    property bool osdShown: false
    property bool osdReady: false           // don't pop up for the volume read at start-up
    Timer { interval: 2500; running: true; onTriggered: root.osdReady = true }
    Timer { id: osdHide; interval: 1400; onTriggered: root.osdShown = false }
    function showOsd(kind, value) {
        if (!osdReady || openMenu === "cc") return;     // the Control Center sliders already show the level
        osdKind = kind; osdValue = Math.max(0, Math.min(1, value)); osdShown = true; osdHide.restart();
    }
    onVolumeChanged: showOsd("volume", volume)
    onMutedChanged: showOsd("volume", muted ? 0 : volume)
    Process {
        id: brightOsdRead
        command: ["sh", "-c", "echo $(brightnessctl get) $(brightnessctl max)"]
        stdout: StdioCollector { onStreamFinished: { var p = text.trim().split(" "); if (p.length === 2 && +p[1] > 0) { root.brightness = +p[0] / +p[1]; root.showOsd("brightness", root.brightness); } } }
    }
    IpcHandler {
        target: "osd"
        function brightness(): void { brightOsdRead.running = true; }
        function volume(): void { root.showOsd("volume", root.muted ? 0 : root.volume); }
    }

    Variants {
        model: Quickshell.screens
        PanelWindow {
            id: osdWin
            required property var modelData
            screen: modelData
            readonly property bool here: Hyprland.focusedMonitor === null || Hyprland.focusedMonitor.name === modelData.name
            visible: here && (root.osdShown || osdBox.opacity > 0)
            anchors { bottom: true }
            margins { bottom: Math.round(modelData.height * 0.14) }
            implicitWidth: 200; implicitHeight: 200
            exclusionMode: ExclusionMode.Ignore
            color: "transparent"
            mask: Region {}                                   // clicks go straight through
            WlrLayershell.namespace: "macbar-osd"
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

            Rectangle {
                id: osdBox
                anchors.fill: parent
                radius: 22
                color: Qt.rgba(0.094, 0.094, 0.145, 0.88)       // mantle
                border.width: 1; border.color: root.surface0
                opacity: root.osdShown ? 1 : 0
                Behavior on opacity { NumberAnimation { duration: root.osdShown ? 90 : 450 } }

                Text {
                    anchors { horizontalCenter: parent.horizontalCenter; top: parent.top; topMargin: 34 }
                    text: root.osdKind === "brightness" ? "󰃠"
                        : (root.muted || root.osdValue === 0) ? "󰝟" : root.osdValue < 0.34 ? "󰕿" : root.osdValue < 0.67 ? "󰖀" : "󰕾"
                    color: root.textC
                    font.family: root.icons; font.pixelSize: 96
                }
                Row {                                         // 16 blocks
                    anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 30 }
                    spacing: 2
                    Repeater {
                        model: 16
                        Rectangle {
                            required property int index
                            width: 8; height: 8; radius: 1
                            color: index < Math.round(root.osdValue * 16) && !(root.osdKind === "volume" && root.muted)
                                   ? (root.osdKind === "brightness" ? root.yellow : root.lavender) : root.surface1
                        }
                    }
                }
            }
        }
    }
}
