#!/usr/bin/env python3
"""Lion theme for MacShell (github.com/0-ss/MacShell).

Usage:  python3 lion-patch.py ~/.config/quickshell/MacShell
        (the folder holding MacBar.qml, MacDock.qml, WindowDecor.qml)
Safe to run again (after macshell-update, or over the first version of this patch).

Adds a "lionTheme" setting. Turn it on in ~/.config/macbar/settings.json:  "lionTheme": true
Every edit is checked first; if any anchor text is missing nothing is written.
Backups are saved as *.qml.prelion.
"""
import sys, pathlib, shutil

D = pathlib.Path(sys.argv[1] if len(sys.argv) > 1 else ".")

EDITS = {
"MacBar.qml": [
# 1. the setting
("""    property string barStyle: "liquid"        // "liquid" = Apple Liquid Glass popovers, "blur" = flat translucent
""",
"""    property string barStyle: "liquid"        // "liquid" = Apple Liquid Glass popovers, "blur" = flat translucent
    property bool lionTheme: false            // OS X Lion look (gradient menu bar, shelf dock, grey titlebars); turns Liquid Glass off
"""),
# 2. saved / loaded with the other settings
(""""barStyle", "barGlass", "glassRim",""", """"barStyle", "lionTheme", "barGlass", "glassRim","""),
# 3. dark text + black logo on the light bar
("""    readonly property bool barTextDark: false
""", """    readonly property bool barTextDark: lionTheme
"""),
# 4. no glass while Lion is on
("""    readonly property bool liquidActive: barStyle === "liquid" && glassState === "ready" && !gaming
""", """    readonly property bool liquidActive: barStyle === "liquid" && glassState === "ready" && !gaming && !lionTheme
"""),
# 5. the bar strip
("""            readonly property bool fillOn: root.barBgOpacity > 0.001
""", """            readonly property bool fillOn: root.lionTheme || root.barBgOpacity > 0.001
"""),
("""            Rectangle {
                anchors.fill: parent
                color: !barBgWin.fillOn ? "transparent" : Qt.rgba(0.10, 0.10, 0.11, root.barBgOpacity)
            }
""", """            Rectangle {
                visible: !root.lionTheme
                anchors.fill: parent
                color: !barBgWin.fillOn ? "transparent" : Qt.rgba(0.10, 0.10, 0.11, root.barBgOpacity)
            }
            // ── Lion menu bar: light grey gradient, white top highlight, dark bottom line ──
            Rectangle {
                visible: root.lionTheme
                anchors.fill: parent
                gradient: Gradient {
                    GradientStop { position: 0.0; color: "#f4f4f4" }
                    GradientStop { position: 0.5; color: "#e3e3e3" }
                    GradientStop { position: 1.0; color: "#d2d2d2" }
                }
                Rectangle { anchors { left: parent.left; right: parent.right; top: parent.top } height: 1; color: Qt.rgba(1, 1, 1, 0.9) }
                Rectangle { anchors { left: parent.left; right: parent.right; bottom: parent.bottom } height: 1; color: "#8e8e8e" }
            }
"""),
# 6. no feather fade under a solid bar
("""                    readonly property bool wanted: root.barEnabled && !(root.barGlass && root.liquidActive) && root.barBgOpacity <= 0.001
""", """                    readonly property bool wanted: root.barEnabled && !root.lionTheme && !(root.barGlass && root.liquidActive) && root.barBgOpacity <= 0.001
"""),
# 7. GGlass (Control Center, Spotlight, popovers): Lion panels instead of glass
("""    component GGlass: Item {
        id: gg
        required property var gx
""", """    component GGlass: Item {
        id: gg
        required property var gx
        property bool linen: false          // Lion: dark linen instead of a plain panel
        LionLinen { visible: root.lionTheme && gg.linen; anchors.fill: parent; radius: Math.min(gg.cornerR, 10) }
"""),
("""            visible: !gg.gx.liquid
            anchors.fill: parent
            radius: gg.cornerR
""", """            visible: !gg.gx.liquid && !(root.lionTheme && gg.linen)
            anchors.fill: parent
            radius: root.lionTheme ? Math.min(gg.cornerR, 10) : gg.cornerR
"""),
("""            color: gg.gx.dark ? Qt.rgba(0.10, 0.10, 0.11, gg.gx.tint) : Qt.rgba(1, 1, 1, gg.gx.tint * 0.55)
""", """            color: root.lionTheme ? (gg.gx.dark ? Qt.rgba(0.15, 0.15, 0.16, 0.88) : Qt.rgba(0.97, 0.97, 0.97, 0.97))
                                  : (gg.gx.dark ? Qt.rgba(0.10, 0.10, 0.11, gg.gx.tint) : Qt.rgba(1, 1, 1, gg.gx.tint * 0.55))
"""),
# 8. LGlass (menus): solid Lion menus, small corners
("""            visible: !g.liquid
            anchors.fill: parent
            radius: g.cornerR
            color: g.dark ? Qt.rgba(0.12, 0.12, 0.13, 0.30 + g.tint * 0.9) : Qt.rgba(1, 1, 1, 0.30 + g.tint * 0.7)
""", """            visible: !g.liquid
            anchors.fill: parent
            radius: root.lionTheme ? Math.min(g.cornerR, 6) : g.cornerR
            color: root.lionTheme ? (g.dark ? Qt.rgba(0.15, 0.15, 0.16, 0.96) : Qt.rgba(0.98, 0.98, 0.98, 0.96))
                                  : (g.dark ? Qt.rgba(0.12, 0.12, 0.13, 0.30 + g.tint * 0.9) : Qt.rgba(1, 1, 1, 0.30 + g.tint * 0.7))
"""),
# 9. Control Center: one linen slab behind the controls
("""                        active: root.ccStyle === "macos"
                        x: -12; y: -12
""", """                        active: root.ccStyle === "macos" || root.lionTheme
                        x: -12; y: -12
"""),
("""                            GGlass { anchors.fill: parent; gx: ccg; cornerR: 24; thickness: 26; strengthMul: 1.0; shadowAmt: 0.6 }
                            CornerBorder { z: 2;""", """                            GGlass { anchors.fill: parent; gx: ccg; cornerR: 24; thickness: 26; strengthMul: 1.0; shadowAmt: 0.6; linen: true }
                            CornerBorder { visible: !root.lionTheme; z: 2;"""),
],

"MacDock.qml": [# 1. follow the bar's setting
("""    property string dockStyle: "blur"   // "blur" = Normal Blur, "liquid" = Apple Liquid Glass
""", """    property string dockStyle: "blur"   // "blur" = Normal Blur, "liquid" = Apple Liquid Glass
    readonly property bool lionTheme: bar ? bar.lionTheme === true : false     // set in ~/.config/macbar/settings.json
"""),
# 2. no glass
("""    readonly property bool liquidActive: dockStyle === "liquid" && glassState === "ready" && !(bar && bar.gaming)
""", """    readonly property bool liquidActive: dockStyle === "liquid" && glassState === "ready" && !(bar && bar.gaming) && !lionTheme
"""),
# 3. hide the blur slab and add the Lion shelf after it
("""                    Rectangle {
                        visible: !root.liquidActive
                        anchors.fill: parent
                        radius: root.cornerRadius
""", """                    // ── Lion: glass shelf in perspective. Two fixed end caps (painted once) + plain rectangles,
                    //    so nothing repaints while the Dock widens under magnification ──
                    Item {
                        id: lionShelf
                        visible: root.lionTheme
                        readonly property real lip: 4                                      // front edge
                        readonly property real topH: root.bottomPad + root.iconSize * 0.32   // depth of the shelf
                        readonly property real inset: Math.round(topH * 0.95)            // slant of the ends
                        anchors { left: parent.left; right: parent.right; bottom: parent.bottom; leftMargin: -inset; rightMargin: -inset }
                        height: topH + lip
                        readonly property color c0: Qt.rgba(1, 1, 1, 0.30)                  // back of the shelf
                        readonly property color c1: Qt.rgba(0.84, 0.88, 0.94, 0.62)          // front of the shelf
                        Rectangle {                                                        // middle of the top surface
                            x: lionShelf.inset; y: 0; width: parent.width - 2 * lionShelf.inset; height: lionShelf.topH
                            gradient: Gradient {
                                GradientStop { position: 0.0; color: lionShelf.c0 }
                                GradientStop { position: 1.0; color: lionShelf.c1 }
                            }
                            Rectangle { anchors { left: parent.left; right: parent.right; top: parent.top } height: 1; color: Qt.rgba(1, 1, 1, 0.8) }
                        }
                        Repeater {                                                         // sloped ends, right one mirrored
                            model: 2
                            delegate: Canvas {
                                id: lcap
                                required property int index
                                width: lionShelf.inset; height: lionShelf.topH
                                x: index === 0 ? 0 : lionShelf.width - width
                                antialiasing: true
                                transform: Scale { origin.x: lcap.width / 2; xScale: lcap.index === 0 ? 1 : -1 }
                                onWidthChanged: requestPaint()
                                onHeightChanged: requestPaint()
                                onPaint: {
                                    var c = getContext("2d"), W = width, H = height;
                                    c.reset();
                                    var g = c.createLinearGradient(0, 0, 0, H);
                                    g.addColorStop(0, "rgba(255,255,255,0.30)");
                                    g.addColorStop(1, "rgba(214,224,240,0.62)");
                                    c.fillStyle = g;
                                    c.beginPath(); c.moveTo(W, 0); c.lineTo(W, H); c.lineTo(0, H); c.closePath(); c.fill();
                                    c.strokeStyle = "rgba(255,255,255,0.55)"; c.lineWidth = 1;
                                    c.beginPath(); c.moveTo(W, 0.5); c.lineTo(0.5, H); c.stroke();
                                }
                            }
                        }
                        Rectangle {                                                        // front lip
                            x: 0; y: lionShelf.topH; width: parent.width; height: lionShelf.lip
                            gradient: Gradient {
                                GradientStop { position: 0.0; color: Qt.rgba(1, 1, 1, 0.90) }
                                GradientStop { position: 0.45; color: Qt.rgba(0.72, 0.76, 0.83, 0.75) }
                                GradientStop { position: 1.0; color: Qt.rgba(0.20, 0.22, 0.26, 0.65) }
                            }
                        }
                    }

                    Rectangle {
                        visible: !root.liquidActive && !root.lionTheme
                        anchors.fill: parent
                        radius: root.cornerRadius
"""),
# 4. no rounded-slab edge details in Lion
("""                    MenuBorder {
                        anchors.fill: parent      // no z: stays below the icon row, so magnified icons are drawn over the border
""", """                    MenuBorder {
                        visible: !root.lionTheme
                        anchors.fill: parent      // no z: stays below the icon row, so magnified icons are drawn over the border
"""),
("""                    Repeater {
                        model: 2
                        delegate: Canvas {
                            id: cap
""", """                    Repeater {
                        model: root.lionTheme ? 0 : 2
                        delegate: Canvas {
                            id: cap
"""),
("""                        active: !(root.liquidActive && root.dockGlassNew)
""", """                        active: !root.lionTheme && !(root.liquidActive && root.dockGlassNew)
"""),
# 5. glowing blue running-app lights
("""                                Rectangle {
                                    visible: !cell.isSep && cell.modelData.running && root.showIndicators
                                    width: 4; height: 4; radius: 2
                                    color: root.dockDark ? Qt.rgba(1, 1, 1, 0.85) : Qt.rgba(0, 0, 0, 0.6)
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    y: cell.height + 3
                                }
""", """                                Rectangle {                                    // Lion: soft glow under the light
                                    visible: root.lionTheme && !cell.isSep && cell.modelData.running && root.showIndicators
                                    width: 16; height: 7; radius: 3.5
                                    color: Qt.rgba(0.55, 0.80, 1.0, 0.35)
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    y: cell.height + 1.5
                                }
                                Rectangle {
                                    visible: !cell.isSep && cell.modelData.running && root.showIndicators
                                    width: root.lionTheme ? 7 : 4; height: root.lionTheme ? 3 : 4; radius: root.lionTheme ? 1.5 : 2
                                    color: root.lionTheme ? "#e4f4ff" : (root.dockDark ? Qt.rgba(1, 1, 1, 0.85) : Qt.rgba(0, 0, 0, 0.6))
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    y: cell.height + 3
                                }
"""),
# 6. icon reflections on the shelf (mirror plane = where the icons rest, so a bouncing icon's reflection drops away)
("""                                    colorizationColor: root.iconTintColor
                                }
""", """                                    colorizationColor: root.iconTintColor
                                }
                                Item {                                         // Lion: reflection on the shelf
                                    readonly property real up: Math.round(img.lift + img.armLift)
                                    visible: root.lionTheme && !cell.isSep && !cell.thumbReady
                                    x: img.x; width: img.width
                                    y: img.y + img.height
                                    height: up + root.bottomPad
                                    clip: true
                                    opacity: 0.22
                                    Image {
                                        y: 2 * parent.up
                                        width: img.width; height: img.height
                                        source: img.source
                                        sourceSize: img.sourceSize
                                        fillMode: Image.PreserveAspectFit
                                        smooth: true; mipmap: true; asynchronous: true
                                        transform: Scale { origin.y: img.height / 2; yScale: -1 }
                                    }
                                }
"""),
],

"WindowDecor.qml": [# 1. Lion flag; Lion windows are always light
("""    readonly property bool darkMode: dock ? dock.darkMode : true
""", """    readonly property bool lion: hub && hub.bar ? hub.bar.lionTheme === true : false
    readonly property bool darkMode: !lion && (dock ? dock.darkMode : true)
    readonly property color lionBottomActive: "#cdcdcd"
    readonly property color lionBottomInactive: "#e6e6e6"
"""),
("""    readonly property color barLine: darkMode ? Qt.rgba(0, 0, 0, 0.55) : Qt.rgba(0, 0, 0, 0.13)
""", """    readonly property color barLine: lion ? Qt.rgba(0, 0, 0, 0.32) : (darkMode ? Qt.rgba(0, 0, 0, 0.55) : Qt.rgba(0, 0, 0, 0.13))
"""),
# 2. corner wedges match the bottom of the gradient
("""                        property color fillColor: deco.barColor
""", """                        property color fillColor: root.lion ? (deco.active ? root.lionBottomActive : root.lionBottomInactive) : deco.barColor
"""),
# 3. gradient titlebar
("""                        Rectangle {
                            width: parent.width; height: root.barH + deco.r + 2
                            radius: deco.r
                            color: deco.barColor
                            Behavior on color { ColorAnimation { duration: 160 } }
                        }
""", """                        Rectangle {
                            width: parent.width; height: root.barH + deco.r + 2
                            radius: deco.r
                            color: deco.barColor
                            Behavior on color { ColorAnimation { duration: 160 } }
                        }
                        Rectangle {                                  // Lion: grey gradient + white top highlight
                            visible: root.lion
                            width: parent.width; height: root.barH + deco.r + 2
                            radius: deco.r
                            gradient: Gradient {
                                GradientStop { position: 0.0; color: deco.active ? "#ececec" : "#f7f7f7" }
                                GradientStop { position: root.barH / (root.barH + deco.r + 2); color: deco.active ? root.lionBottomActive : root.lionBottomInactive }
                            }
                            Rectangle { x: deco.r; width: parent.width - 2 * deco.r; height: 1; color: Qt.rgba(1, 1, 1, 0.85) }
                        }
"""),
# 4. Lion title: regular weight
("""                        font.family: Fonts.forWeight(Font.DemiBold, root.fam)
                        font.weight: Font.DemiBold
                        font.pixelSize: 13
""", """                        font.family: root.lion ? root.fam : Fonts.forWeight(Font.DemiBold, root.fam)
                        font.weight: root.lion ? Font.Normal : Font.DemiBold
                        font.pixelSize: 13
"""),
# 5. glossy traffic lights
("""                                    Behavior on color { ColorAnimation { duration: 120 } }
                                    TLGlyph {
""", """                                    Behavior on color { ColorAnimation { duration: 120 } }
                                    Rectangle {                      // Lion: glass highlight on the top half
                                        visible: root.lion
                                        x: 2; y: 1; width: parent.width - 4; height: parent.height * 0.5
                                        radius: height / 2
                                        gradient: Gradient {
                                            GradientStop { position: 0.0; color: Qt.rgba(1, 1, 1, 0.75) }
                                            GradientStop { position: 1.0; color: Qt.rgba(1, 1, 1, 0.05) }
                                        }
                                    }
                                    TLGlyph {
"""),
],
}

HERE = pathlib.Path(__file__).resolve().parent / "MacShell"
ASSETS = ["LionLinen.qml", "lion-linen.png"]

# check everything first; an edit whose result is already there is skipped
todo = {}
for name, edits in EDITS.items():
    p = D / name
    if not p.exists():
        sys.exit(f"missing {p} (pass the folder that holds MacBar.qml)")
    s = p.read_text()
    changed = False
    for i, (old, new) in enumerate(edits, 1):
        if new in s:
            continue
        n = s.count(old)
        if n != 1:
            sys.exit(f"{name} edit {i}: anchor found {n} times (MacShell changed?). Nothing written.")
        s = s.replace(old, new); changed = True
    if changed:
        todo[p] = s
for a in ASSETS:
    if not (HERE / a).exists():
        sys.exit(f"missing {HERE / a} (keep the MacShell folder next to this script)")

for p, s in todo.items():
    b = pathlib.Path(str(p) + ".prelion")
    if not b.exists():
        shutil.copy2(p, b)
    p.write_text(s)
    print("patched", p.name)
for a in ASSETS:
    shutil.copy2(HERE / a, D / a)
print('done. Add  "lionTheme": true  to ~/.config/macbar/settings.json, then restart:  pkill -x qs; sh ~/.local/bin/macshell-start')
