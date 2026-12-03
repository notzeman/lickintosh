import QtQuick
import QtQuick.VectorImage
import Quickshell
import Quickshell.Io

Item {
    id: root

    property int iconSize: 14
    property string color: "#fff"

    property int networkStrength: 0
    property bool nmcliExists: true
    property bool ethernet: false

    Process {
        id: nmMonitor
        command: ["nmcli", "monitor"]
        running: true
        stdout: SplitParser {
            onRead: {
                if (!debounceTimer.running) {
                    debounceTimer.start();
                }
            }
        }
    }

    Timer {
        id: debounceTimer
        interval: 500 
        repeat: false
        onTriggered: {
            fetchSignal.running = true
            fetchType.running = true
        }
    }

    Process {
        id: fetchSignal
        command: ["sh", "-c", "nmcli -t -f IN-USE,SIGNAL dev wifi | grep '^\\*' | cut -d':' -f2"]
        stdout: StdioCollector {
            onStreamFinished: {
                let strength = parseInt(text.trim());
                if (!isNaN(strength)) {
                    root.networkStrength = strength;
                } else {
                    root.networkStrength = 0;
                }
            }
        }
    }

    Process {
        id: fetchType
        command: ["sh", "-c", "nmcli -t -f TYPE,STATE device status 2>/dev/null | awk -F: '$1==\"ethernet\" && $2==\"connected\"{print \"yes\"; found=1} END{if(!found) print \"no\"}'"]
        stdout: StdioCollector {
            onStreamFinished: root.ethernet = text.trim() === "yes"
        }
    }

    Component.onCompleted: {
        fetchSignal.running = true
        fetchType.running = true
    }

    property string networkIcon: {
        if (ethernet) return "ethernet.svg";
        if (networkStrength == 0) return "wifi-off-clear.svg";
        if (networkStrength > 90) return "nm-signal-100-symbolic.svg";
        if (networkStrength > 66) return "nm-signal-66-symbolic.svg";
        if (networkStrength > 33) return "nm-signal-33-symbolic.svg";
        return "nm-signal-0-symbolic.svg";
    }

    implicitWidth: iconSize
    implicitHeight: iconSize

    VectorImage {
        source: "../../../../assets/icons/wifi/" + networkIcon
        width: root.iconSize
        height: root.iconSize
        anchors.centerIn: parent
        preferredRendererType: VectorImage.CurveRenderer
    }
}
