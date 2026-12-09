import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import qs.services
import qs.components.glass

// Centred system/power menu modelled on Omarchy's "System" menu
// (Super+Esc). Same entries and commands as Omarchy, except Lock, which uses
// the Lickintosh lock screen.
Scope {
    id: root

    property bool opened: false
    signal closeRequested()

    property bool canHibernate: false
    property bool canSuspend: true

    readonly property var items: {
        var out = [
            { icon: "󱄄", label: "Screensaver", cmd: ["omarchy-launch-screensaver", "force"] },
            { icon: "\uf023", label: "Lock",        cmd: ["hyprctl", "dispatch", "hl.dsp.global(\"lickintosh:lock\")"] }
        ]
        if (root.canSuspend)   out.push({ icon: "󰒲", label: "Suspend",   cmd: ["systemctl", "suspend"] })
        if (root.canHibernate) out.push({ icon: "󰤁", label: "Hibernate", cmd: ["systemctl", "hibernate"] })
        out.push({ icon: "󰍃", label: "Logout",   cmd: ["omarchy-system", "logout"] })
        out.push({ icon: "󰜉", label: "Reboot",   cmd: ["omarchy-system", "reboot"] })
        out.push({ icon: "󰐥", label: "Shutdown", cmd: ["omarchy-system", "shutdown"] })
        return out
    }

    // Same availability checks Omarchy uses, refreshed each time the menu opens
    Process {
        id: probe
        command: ["sh", "-c", "omarchy-hibernation-available && ! omarchy-sleep-disabled && echo hib; ! omarchy-toggle-enabled suspend-off && ! omarchy-sleep-disabled && echo sus; true"]
        stdout: StdioCollector {
            onStreamFinished: {
                root.canHibernate = this.text.indexOf("hib") !== -1
                root.canSuspend = this.text.indexOf("sus") !== -1
            }
        }
    }
    onOpenedChanged: if (opened) probe.running = true

    function run(item) {
        root.closeRequested()
        // let the menu disappear before locking / suspending
        Qt.callLater(function() { Quickshell.execDetached(item.cmd) })
    }

    LazyLoader {
        active: root.opened

        PanelWindow {
            id: win
            anchors { top: true; bottom: true; left: true; right: true }
            exclusionMode: ExclusionMode.Ignore
            color: "transparent"
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.namespace: "quickshell:power"
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive

            property int current: 0

            GlassBackdrop { element: "power" }

            Rectangle {
                anchors.fill: parent
                color: "#26000000"
                MouseArea { anchors.fill: parent; onClicked: root.closeRequested() }
            }

            Item {
                id: panel
                anchors.centerIn: parent
                width: 320
                height: col.implicitHeight + 24

                // same liquid-glass material as the launcher
                BoxGlass {
                    anchors.fill: parent
                    radius: 22
                    transparent: true
                    highlightEnabled: false
                }

                opacity: 0
                scale: 0.97
                Component.onCompleted: { opacity = 1; scale = 1 }
                Behavior on opacity { NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }
                Behavior on scale { NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }

                MouseArea { anchors.fill: parent }   // swallow clicks on the panel

                // glass pill behind the focused row; slides between rows
                BoxGlass {
                    id: focusGlass
                    readonly property Item target: rowRepeater.count > 0 ? rowRepeater.itemAt(win.current) : null
                    x: col.x
                    y: col.y + (focusGlass.target ? focusGlass.target.y : 0)
                    width: col.width
                    height: 40
                    radius: 12
                    color: "#1fffffff"
                    light: "#66ffffff"
                    rimStrength: 1.2
                    visible: focusGlass.target !== null
                    Behavior on y { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }
                }

                focus: true
                Keys.onPressed: function(e) {
                    var n = root.items.length
                    if (e.key === Qt.Key_Escape) { root.closeRequested(); e.accepted = true }
                    else if (e.key === Qt.Key_Down || e.key === Qt.Key_J || e.key === Qt.Key_Tab) { win.current = (win.current + 1) % n; e.accepted = true }
                    else if (e.key === Qt.Key_Up || e.key === Qt.Key_K || e.key === Qt.Key_Backtab) { win.current = (win.current - 1 + n) % n; e.accepted = true }
                    else if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter) { root.run(root.items[win.current]); e.accepted = true }
                }

                Column {
                    id: col
                    anchors.top: parent.top
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.margins: 12
                    spacing: 2

                    Text {
                        text: "System"
                        color: "#b3ffffff"
                        font.pixelSize: 13
                        font.family: "SF Pro Text"
                        font.weight: Font.DemiBold
                        leftPadding: 10
                        bottomPadding: 6
                        topPadding: 2
                    }

                    Repeater {
                        id: rowRepeater
                        model: root.items
                        delegate: Rectangle {
                            id: row
                            required property var modelData
                            required property int index
                            width: col.width
                            height: 40
                            radius: 10
                            color: "transparent"

                            Text {
                                id: ico
                                anchors.left: parent.left
                                anchors.leftMargin: 14
                                anchors.verticalCenter: parent.verticalCenter
                                width: 22
                                text: row.modelData.icon
                                color: "#ffffff"
                                font.pixelSize: 17
                                font.family: "JetBrainsMono Nerd Font"
                            }
                            Text {
                                anchors.left: ico.right
                                anchors.leftMargin: 12
                                anchors.verticalCenter: parent.verticalCenter
                                text: row.modelData.label
                                color: "#ffffff"
                                font.pixelSize: 15
                                font.family: "SF Pro Text"
                                font.weight: Font.Medium
                            }

                            MouseArea {
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onEntered: win.current = row.index
                                onClicked: root.run(row.modelData)
                            }
                        }
                    }
                }
            }
        }
    }
}
