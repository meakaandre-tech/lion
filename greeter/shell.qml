// Lion login screen (greetd + Quickshell). OS X Lion's "Name and password" login: dark linen,
// an empty Name field and a Password field, the whole box shakes on a wrong password, Sleep / Restart / Shut Down at the bottom.
//
//   greetd -> /usr/local/bin/lion-greeter -> a tiny Hyprland -> qs -p /usr/local/share/lion-greeter -> your Hyprland
//
//   LION_GREETER_PREVIEW=1 qs -p <this folder>    try it as a window: nothing logs in, any password "works",
//                                                   Ctrl+Shift+Q closes it
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Services.Greetd

ShellRoot {
    id: root
    settings.watchFiles: false

    readonly property bool preview: Quickshell.env("LION_GREETER_PREVIEW") === "1"
    readonly property bool underGreetd: (Quickshell.env("GREETD_SOCK") || "") !== ""
    readonly property string stateDir: Quickshell.env("LION_GREETER_STATE") || "/var/lib/lion-greeter"
    readonly property string font: "Lucida Grande"
    property bool busy: false
    property bool done: false
    property string message: ""
    property int shakes: 0                      // bumped on every failure: the box shakes

    function login(user, pass) {
        if (busy || done || user.trim() === "" || pass === "") return;
        message = "";
        root.pendingPass = pass;
        root.pendingUser = user.trim();
        if (preview) { busy = true; previewTimer.start(); return; }
        if (!underGreetd) { fail(); message = "Not started by greetd"; return; }
        busy = true;
        Greetd.createSession(root.pendingUser);
    }
    property string pendingUser: ""
    property string pendingPass: ""
    function fail() { busy = false; pendingPass = ""; shakes++; }
    function launch() {
        done = true;
        pendingPass = "";
        // greetd runs this through "sh -c" itself; Hyprland 0.53+ is started through start-hyprland
        var inner = "mkdir -p \"$HOME/.cache\" 2>/dev/null; exec start-hyprland >>\"$HOME/.cache/lion-session.log\" 2>&1";
        Greetd.launch(["sh -c '" + inner + "'"],
                      ["XDG_SESSION_TYPE=wayland", "XDG_CURRENT_DESKTOP=Hyprland", "XDG_SESSION_DESKTOP=Hyprland"], true);
    }

    Connections {
        target: Greetd
        function onAuthMessage(message, error, responseRequired, echoResponse) {
            if (responseRequired) Greetd.respond(root.pendingPass);
        }
        function onAuthFailure(message) { Greetd.cancelSession(); root.fail(); }
        function onReadyToLaunch() { root.busy = false; root.launch(); }
    }
    Timer { id: previewTimer; interval: 600; onTriggered: { root.busy = false; Qt.quit(); } }

    // round glass button with a drawn icon (Sleep / Restart / Shut Down)
    component PowerButton: Item {
        id: pb
        property string label: ""
        property string kind: ""            // "sleep" | "restart" | "power"
        property real u: 1
        signal clicked()
        width: 90 * u; height: 82 * u
        Rectangle {
            id: disc
            width: 44 * pb.u; height: width; radius: width / 2
            anchors.horizontalCenter: parent.horizontalCenter
            gradient: Gradient {
                GradientStop { position: 0.0; color: pma.pressed ? "#3a3d42" : "#6b6f76" }
                GradientStop { position: 1.0; color: pma.pressed ? "#55585e" : "#2c2e32" }
            }
            border.width: 1; border.color: Qt.rgba(0, 0, 0, 0.7)
            Rectangle {                     // top gloss
                x: 4 * pb.u; y: 2 * pb.u; width: parent.width - 8 * pb.u; height: parent.height * 0.48; radius: height / 2
                gradient: Gradient {
                    GradientStop { position: 0.0; color: Qt.rgba(1, 1, 1, 0.35) }
                    GradientStop { position: 1.0; color: Qt.rgba(1, 1, 1, 0.02) }
                }
            }
            Canvas {
                anchors.fill: parent
                antialiasing: true
                onPaint: {
                    var c = getContext("2d"), w = width, m = w / 2, r = w * 0.22;
                    c.reset(); c.strokeStyle = "white"; c.fillStyle = "white"; c.lineWidth = w * 0.065; c.lineCap = "round";
                    if (pb.kind === "power") {
                        c.beginPath(); c.arc(m, m + w * 0.02, r, -Math.PI * 0.30, Math.PI * 1.30, false); c.stroke();
                        c.beginPath(); c.moveTo(m, m - r * 1.25); c.lineTo(m, m - r * 0.15); c.stroke();
                    } else if (pb.kind === "restart") {
                        c.beginPath(); c.arc(m, m, r, -Math.PI * 0.35, Math.PI * 1.45, false); c.stroke();
                        var ax = m + r * Math.cos(-Math.PI * 0.35), ay = m + r * Math.sin(-Math.PI * 0.35);
                        c.beginPath(); c.moveTo(ax + w * 0.09, ay - w * 0.04); c.lineTo(ax - w * 0.02, ay + w * 0.07);
                        c.lineTo(ax - w * 0.07, ay - w * 0.08); c.closePath(); c.fill();
                    } else {
                        c.beginPath(); c.arc(m, m, r * 1.05, 0, Math.PI * 2); c.fill();
                        c.globalCompositeOperation = "destination-out";
                        c.beginPath(); c.arc(m + r * 0.55, m - r * 0.45, r * 0.95, 0, Math.PI * 2); c.fill();
                    }
                }
            }
            MouseArea { id: pma; anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: pb.clicked() }
        }
        Text {
            anchors { top: disc.bottom; topMargin: 8 * pb.u; horizontalCenter: parent.horizontalCenter }
            text: pb.label; color: "white"; font.family: root.font; font.pixelSize: 13 * pb.u
            style: Text.Raised; styleColor: Qt.rgba(0, 0, 0, 0.8)
        }
    }

    // white Lion text field with an inset shadow and a grey placeholder
    component LionField: Rectangle {
        id: lf
        property alias text: input.text
        property alias input: input
        property string placeholder: ""
        property bool secret: false
        property real u: 1
        width: 260 * u; height: 30 * u; radius: 4 * u
        color: "white"
        border.width: 1; border.color: input.activeFocus ? "#5b9be6" : "#4a4c50"
        Rectangle {                         // focus ring
            visible: input.activeFocus
            anchors.fill: parent; anchors.margins: -3 * lf.u; radius: lf.radius + 3 * lf.u
            color: "transparent"; border.width: 3 * lf.u; border.color: Qt.rgba(0.36, 0.62, 0.95, 0.55)
        }
        Rectangle {                         // inset shadow along the top
            x: 1; y: 1; width: parent.width - 2; height: 3 * lf.u; radius: lf.radius
            gradient: Gradient {
                GradientStop { position: 0.0; color: Qt.rgba(0, 0, 0, 0.18) }
                GradientStop { position: 1.0; color: Qt.rgba(0, 0, 0, 0) }
            }
        }
        TextInput {
            id: input
            anchors { fill: parent; leftMargin: 9 * lf.u; rightMargin: 9 * lf.u }
            verticalAlignment: TextInput.AlignVCenter
            font.family: root.font; font.pixelSize: 15 * lf.u
            color: "#111"
            echoMode: lf.secret ? TextInput.Password : TextInput.Normal
            passwordCharacter: "●"
            clip: true
            selectByMouse: true
            enabled: !root.busy && !root.done
        }
        Text {
            visible: input.text.length === 0
            anchors { left: parent.left; leftMargin: 9 * lf.u; verticalCenter: parent.verticalCenter }
            text: lf.placeholder; color: "#9a9a9a"; font.family: root.font; font.pixelSize: 15 * lf.u
        }
        MouseArea { anchors.fill: parent; cursorShape: Qt.IBeamCursor; onPressed: mouse => { input.forceActiveFocus(); mouse.accepted = false; } }
    }

    Variants {
        model: Quickshell.screens
        PanelWindow {
            id: win
            required property var modelData
            screen: modelData
            readonly property bool primary: modelData === Quickshell.screens[0]
            readonly property real u: Math.max(0.75, height / 1100)
            anchors { top: true; bottom: true; left: true; right: true }
            exclusionMode: ExclusionMode.Ignore
            color: "#2b2d31"
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.namespace: "lion-greeter"
            WlrLayershell.keyboardFocus: !primary ? WlrKeyboardFocus.None : (root.preview ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.Exclusive)
            Shortcut { sequence: "Ctrl+Shift+Q"; enabled: root.preview; onActivated: Qt.quit() }

            // linen, with Lion's soft vignette
            Image { anchors.fill: parent; source: Qt.resolvedUrl("lion-linen.png"); fillMode: Image.Tile }
            Rectangle {
                anchors.fill: parent
                gradient: Gradient {
                    GradientStop { position: 0.0; color: Qt.rgba(0, 0, 0, 0.35) }
                    GradientStop { position: 0.35; color: Qt.rgba(0, 0, 0, 0.0) }
                    GradientStop { position: 0.75; color: Qt.rgba(0, 0, 0, 0.0) }
                    GradientStop { position: 1.0; color: Qt.rgba(0, 0, 0, 0.45) }
                }
            }

            // top-right: the time, like Lion's login menu bar
            Text {
                anchors { top: parent.top; right: parent.right; topMargin: 10 * win.u; rightMargin: 18 * win.u }
                property var now: new Date()
                Timer { interval: 1000; running: true; repeat: true; onTriggered: parent.now = new Date() }
                text: Qt.formatDateTime(now, "ddd h:mm AP")
                color: "white"; font.family: root.font; font.pixelSize: 14 * win.u
                style: Text.Raised; styleColor: Qt.rgba(0, 0, 0, 0.8)
            }

            Item {
                id: box
                visible: win.primary
                width: 300 * win.u; height: col.height
                anchors.centerIn: parent
                anchors.verticalCenterOffset: -40 * win.u
                opacity: root.done ? 0 : 1
                Behavior on opacity { NumberAnimation { duration: 300 } }

                // Lion's "no" shake
                property real shake: 0
                transform: Translate { x: box.shake }
                SequentialAnimation {
                    id: shakeAnim
                    NumberAnimation { target: box; property: "shake"; to: -18 * win.u; duration: 45 }
                    NumberAnimation { target: box; property: "shake"; to: 16 * win.u; duration: 70 }
                    NumberAnimation { target: box; property: "shake"; to: -12 * win.u; duration: 65 }
                    NumberAnimation { target: box; property: "shake"; to: 8 * win.u; duration: 60 }
                    NumberAnimation { target: box; property: "shake"; to: 0; duration: 55 }
                    ScriptAction { script: { pwField.text = ""; pwField.input.forceActiveFocus(); } }
                }
                Connections { target: root; function onShakesChanged() { shakeAnim.restart(); } }

                Column {
                    id: col
                    width: parent.width
                    spacing: 12 * win.u

                    // generic account picture: grey silhouette in a rounded white frame
                    Rectangle {
                        anchors.horizontalCenter: parent.horizontalCenter
                        width: 96 * win.u; height: width; radius: 10 * win.u
                        color: "#f3f3f3"; border.width: 1; border.color: Qt.rgba(0, 0, 0, 0.6)
                        Rectangle {
                            anchors.fill: parent; anchors.margins: 4 * win.u; radius: 7 * win.u; clip: true
                            gradient: Gradient {
                                GradientStop { position: 0.0; color: "#cfd3d8" }
                                GradientStop { position: 1.0; color: "#9aa0a8" }
                            }
                            Rectangle {     // head
                                width: parent.width * 0.38; height: width; radius: width / 2
                                anchors.horizontalCenter: parent.horizontalCenter; y: parent.height * 0.18
                                color: "#eef0f2"
                            }
                            Rectangle {     // shoulders
                                width: parent.width * 0.78; height: parent.height * 0.6; radius: width / 2
                                anchors.horizontalCenter: parent.horizontalCenter; y: parent.height * 0.62
                                color: "#eef0f2"
                            }
                        }
                    }
                    LionField {
                        id: nameField
                        u: win.u
                        anchors.horizontalCenter: parent.horizontalCenter
                        placeholder: "Name"
                        input.KeyNavigation.tab: pwField.input
                        input.onAccepted: pwField.input.forceActiveFocus()
                    }
                    Row {
                        anchors.horizontalCenter: parent.horizontalCenter
                        anchors.horizontalCenterOffset: 17 * win.u
                        spacing: 8 * win.u
                        LionField {
                            id: pwField
                            u: win.u
                            placeholder: "Password"
                            secret: true
                            input.KeyNavigation.tab: nameField.input
                            input.onAccepted: root.login(nameField.text, pwField.text)
                        }
                        // round arrow button (spins while checking)
                        Rectangle {
                            width: 26 * win.u; height: width; radius: width / 2
                            anchors.verticalCenter: parent.verticalCenter
                            gradient: Gradient {
                                GradientStop { position: 0.0; color: "#7a7e85" }
                                GradientStop { position: 1.0; color: "#3a3c40" }
                            }
                            border.width: 1; border.color: Qt.rgba(0, 0, 0, 0.7)
                            Text {
                                anchors.centerIn: parent
                                text: root.busy ? "…" : "➜"
                                color: "white"; font.pixelSize: 14 * win.u
                            }
                            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: root.login(nameField.text, pwField.text) }
                        }
                    }
                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        visible: root.message !== ""
                        text: root.message; color: "#ffd0d0"; font.family: root.font; font.pixelSize: 13 * win.u
                    }
                }
                Component.onCompleted: nameField.input.forceActiveFocus()
            }

            Row {
                visible: win.primary && !root.done
                anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 40 * win.u }
                spacing: 30 * win.u
                PowerButton { u: win.u; label: "Sleep";     kind: "sleep";   onClicked: if (!root.preview) Quickshell.execDetached(["systemctl", "suspend"]) }
                PowerButton { u: win.u; label: "Restart";   kind: "restart"; onClicked: if (!root.preview) Quickshell.execDetached(["systemctl", "reboot"]) }
                PowerButton { u: win.u; label: "Shut Down"; kind: "power";   onClicked: if (!root.preview) Quickshell.execDetached(["systemctl", "poweroff"]) }
            }
        }
    }
}
