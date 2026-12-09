import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Io
import qs.services
import qs.components
import qs.components.glass

// Centred "Share Wi-Fi" window (QR code + password) with the same liquid
// glass as the launcher. Opened from the QR button in the Wi-Fi panel.
Scope {
    id: root

    // qs -c lickintosh ipc call wifishare open|close
    IpcHandler {
        target: "wifishare"
        function open(): void { WifiShare.open() }
        function close(): void { WifiShare.close() }
    }

    LazyLoader {
        active: WifiShare.shown

        PanelWindow {
            id: win
            anchors { top: true; bottom: true; left: true; right: true }
            exclusionMode: ExclusionMode.Ignore
            color: "transparent"
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.namespace: "quickshell:wifishare"
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive

            GlassBackdrop { element: "spotlight" }

            Rectangle {
                anchors.fill: parent
                color: "#33000000"
                MouseArea { anchors.fill: parent; onClicked: WifiShare.close() }
            }

            Item {
                id: panel
                anchors.centerIn: parent
                width: 340
                height: col.implicitHeight + 44
                focus: true
                Keys.onEscapePressed: WifiShare.close()

                opacity: 0
                scale: 0.97
                Component.onCompleted: { opacity = 1; scale = 1 }
                Behavior on opacity { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }
                Behavior on scale { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }
                Behavior on height { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }

                BoxGlass {
                    anchors.fill: parent
                    radius: 26
                    transparent: true
                    highlightEnabled: false
                }

                MouseArea { anchors.fill: parent }   // keep clicks inside the panel

                // close button
                Rectangle {
                    anchors.top: parent.top
                    anchors.right: parent.right
                    anchors.margins: 14
                    width: 28; height: 28; radius: 14
                    color: Qt.rgba(1, 1, 1, closeArea.containsMouse ? 0.24 : 0.12)
                    CFText { anchors.centerIn: parent; text: "✕"; font.pixelSize: 12; color: "#fff" }
                    MouseArea { id: closeArea; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: WifiShare.close() }
                }

                Column {
                    id: col
                    anchors.top: parent.top
                    anchors.topMargin: 22
                    anchors.horizontalCenter: parent.horizontalCenter
                    width: parent.width - 44
                    spacing: 14

                    CFText {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: "Share Wi-Fi"
                        font.pixelSize: 17
                        font.weight: Font.Bold
                        color: "#fff"
                    }

                    // ---- choose a saved network (not on Wi-Fi right now) ----
                    Column {
                        width: parent.width
                        spacing: 6
                        visible: WifiShare.profile === "" && WifiShare.networks.length > 0

                        CFText {
                            text: "Choose a saved network"
                            font.pixelSize: 12
                            color: "#b3ffffff"
                        }

                        ListView {
                            id: netList
                            width: parent.width
                            height: Math.min(contentHeight, 7 * 48 - 6)
                            clip: true
                            spacing: 6
                            boundsBehavior: Flickable.StopAtBounds
                            model: WifiShare.networks
                            delegate: Rectangle {
                                id: netRow
                                required property var modelData
                                width: netList.width
                                height: 42
                                radius: 12
                                color: Qt.rgba(1, 1, 1, netArea.containsMouse ? 0.18 : 0.08)
                                Behavior on color { ColorAnimation { duration: 120 } }

                                CFVI {
                                    id: netIcon
                                    anchors.left: parent.left
                                    anchors.leftMargin: 12
                                    anchors.verticalCenter: parent.verticalCenter
                                    size: 16
                                    icon: "wifi/nm-signal-100-symbolic.svg"
                                    color: "#fff"
                                }
                                CFText {
                                    anchors.left: netIcon.right
                                    anchors.leftMargin: 10
                                    anchors.right: parent.right
                                    anchors.rightMargin: 12
                                    anchors.verticalCenter: parent.verticalCenter
                                    elide: Text.ElideRight
                                    textFormat: Text.PlainText
                                    text: netRow.modelData.name
                                    font.pixelSize: 14
                                    color: "#fff"
                                }
                                MouseArea {
                                    id: netArea
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: WifiShare.select(netRow.modelData.name)
                                }
                            }
                        }
                    }

                    // ---- status ----
                    CFText {
                        anchors.horizontalCenter: parent.horizontalCenter
                        visible: WifiShare.error !== "" || (WifiShare.loading && WifiShare.qrUrl === "")
                        text: WifiShare.error !== "" ? WifiShare.error : "Loading…"
                        font.pixelSize: 13
                        color: WifiShare.error !== "" ? "#ff9f0a" : "#b3ffffff"
                    }

                    // ---- QR code ----
                    Rectangle {
                        anchors.horizontalCenter: parent.horizontalCenter
                        visible: WifiShare.qrUrl !== ""
                        width: 220; height: 220; radius: 18
                        color: "#ffffff"
                        Image {
                            anchors.centerIn: parent
                            width: 196; height: 196
                            source: WifiShare.qrUrl
                            fillMode: Image.PreserveAspectFit
                            smooth: false
                            cache: false
                        }
                    }

                    CFText {
                        anchors.horizontalCenter: parent.horizontalCenter
                        visible: WifiShare.qrUrl !== ""
                        width: parent.width
                        horizontalAlignment: Text.AlignHCenter
                        elide: Text.ElideRight
                        textFormat: Text.PlainText
                        text: WifiShare.ssid
                        font.pixelSize: 16
                        font.weight: Font.DemiBold
                        color: "#fff"
                    }

                    CFText {
                        anchors.horizontalCenter: parent.horizontalCenter
                        visible: WifiShare.qrUrl !== ""
                        text: "Scan with a phone camera to join"
                        font.pixelSize: 12
                        color: "#b3ffffff"
                    }

                    // ---- password + copy ----
                    Rectangle {
                        visible: WifiShare.qrUrl !== ""
                        width: parent.width
                        height: 44
                        radius: 14
                        color: Qt.rgba(1, 1, 1, 0.10)

                        CFText {
                            anchors.left: parent.left
                            anchors.leftMargin: 14
                            anchors.right: copyBtn.left
                            anchors.rightMargin: 8
                            anchors.verticalCenter: parent.verticalCenter
                            elide: Text.ElideRight
                            textFormat: Text.PlainText
                            text: WifiShare.password !== "" ? WifiShare.password : "No password"
                            font.pixelSize: 15
                            font.family: "JetBrainsMono Nerd Font"
                            color: "#fff"
                        }

                        Rectangle {
                            id: copyBtn
                            visible: WifiShare.password !== ""
                            anchors.right: parent.right
                            anchors.rightMargin: 7
                            anchors.verticalCenter: parent.verticalCenter
                            width: copyTxt.implicitWidth + 22; height: 30; radius: 10
                            color: Qt.rgba(1, 1, 1, copyArea.containsMouse ? 0.26 : 0.16)
                            property bool copied: false
                            CFText { id: copyTxt; anchors.centerIn: parent; text: copyBtn.copied ? "Copied" : "Copy"; font.pixelSize: 12; color: "#fff" }
                            Timer { id: copyReset; interval: 1500; onTriggered: copyBtn.copied = false }
                            MouseArea {
                                id: copyArea
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    Quickshell.execDetached(["wl-copy", "--", WifiShare.password])
                                    copyBtn.copied = true
                                    copyReset.restart()
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
