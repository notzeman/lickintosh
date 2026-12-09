pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io

// Current connection details for the top-bar network tooltip (only polled
// while the tooltip is shown), plus "turn Wi-Fi off while USB tethering".
Singleton {
    id: root

    reloadableId: "netInfo"

    // ---- connection details --------------------------------------------
    property int  watchers: 0                 // tooltip open -> > 0
    property bool online: false
    property string device: ""
    property string kind: ""                  // "wifi" | "ethernet" | "tether"
    property string connection: ""           // SSID / profile name
    property string ip: ""
    property string gateway: ""
    property string dns: ""
    property int    signal: -1                // Wi-Fi only
    property real   latencyMs: -1             // ping to 1.1.1.1
    property bool   tethered: false           // a USB tether is connected

    readonly property string kindLabel: root.kind === "tether" ? "USB tethering"
                                      : root.kind === "wifi" ? "Wi-Fi"
                                      : root.kind === "ethernet" ? "Ethernet" : ""

    function watch(on) { root.watchers = Math.max(0, root.watchers + (on ? 1 : -1)); if (on) root.refresh() }
    function refresh() { if (!infoProc.running) infoProc.running = true; if (!pingProc.running) pingProc.running = true }

    // route -> device / source IP / gateway; driver -> tether?; nmcli -> name, DNS, signal
    Process {
        id: infoProc
        command: ["bash", "-c",
            "r=$(ip -o route get 1.1.1.1 2>/dev/null) || { echo offline; exit 0; }; " +
            "dev=$(sed -n 's/.* dev \\([^ ]*\\).*/\\1/p' <<<\"$r\"); src=$(sed -n 's/.* src \\([^ ]*\\).*/\\1/p' <<<\"$r\"); gw=$(sed -n 's/.* via \\([^ ]*\\).*/\\1/p' <<<\"$r\"); " +
            "drv=$(basename \"$(readlink -f /sys/class/net/$dev/device/driver 2>/dev/null)\" 2>/dev/null); " +
            "t=$(nmcli -t -g GENERAL.TYPE device show \"$dev\" 2>/dev/null); con=$(nmcli -t -g GENERAL.CONNECTION device show \"$dev\" 2>/dev/null); " +
            "dns=$(nmcli -t -g IP4.DNS device show \"$dev\" 2>/dev/null | tr '\\n|' '  ' | xargs); " +
            "sig=$(nmcli -t -f IN-USE,SIGNAL dev wifi 2>/dev/null | sed -n 's/^\\*://p' | head -1); " +
            "printf 'dev=%s\\nip=%s\\ngw=%s\\ndrv=%s\\ntype=%s\\ncon=%s\\ndns=%s\\nsig=%s\\n' \"$dev\" \"$src\" \"$gw\" \"$drv\" \"$t\" \"$con\" \"$dns\" \"$sig\""]
        stdout: StdioCollector {
            onStreamFinished: {
                var t = this.text
                if (t.indexOf("offline") === 0) { root.online = false; root.device = ""; return }
                var m = {}
                var lines = t.split("\n")
                for (var i = 0; i < lines.length; i++) {
                    var k = lines[i].indexOf("=")
                    if (k > 0) m[lines[i].slice(0, k)] = lines[i].slice(k + 1)
                }
                var tether = ["rndis_host", "cdc_ether", "cdc_ncm", "ipheth"].indexOf(m.drv) !== -1
                root.online = !!m.dev
                root.device = m.dev || ""
                root.ip = m.ip || ""
                root.gateway = m.gw || ""
                root.dns = m.dns || ""
                root.kind = tether ? "tether" : (m.type === "wifi" ? "wifi" : (m.type ? "ethernet" : ""))
                root.connection = m.con || ""
                root.signal = root.kind === "wifi" && m.sig !== "" ? Number(m.sig) : -1
            }
        }
    }

    Process {
        id: pingProc
        command: ["bash", "-c", "ping -n -c 1 -W 2 1.1.1.1 2>/dev/null | sed -n 's/.*time=\\([0-9.]*\\).*/\\1/p'"]
        stdout: StdioCollector {
            onStreamFinished: { var v = parseFloat(this.text); root.latencyMs = isFinite(v) ? v : -1 }
        }
    }

    Timer {
        interval: 3000
        repeat: true
        running: root.watchers > 0
        onTriggered: root.refresh()
    }

    // ---- turn Wi-Fi off while a USB tether is connected ------------------
    readonly property bool tetherWifiOff: ShellConfig.options.network.wifiOffOnTether
    property bool _weTurnedWifiOff: false

    Process {
        id: tetherProc
        command: ["bash", "-c",
            "for d in $(nmcli -t -f DEVICE,STATE device 2>/dev/null | awk -F: '$2==\"connected\"{print $1}'); do " +
            "drv=$(basename \"$(readlink -f /sys/class/net/$d/device/driver 2>/dev/null)\" 2>/dev/null); " +
            "case \"$drv\" in rndis_host|cdc_ether|cdc_ncm|ipheth) echo tether; exit 0;; esac; done; echo none; " +
            ""]
        stdout: StdioCollector {
            onStreamFinished: {
                root.tethered = this.text.indexOf("tether") === 0
                if (!root.tetherWifiOff) return
                if (root.tethered && !root._weTurnedWifiOff) {
                    root._weTurnedWifiOff = true
                    Quickshell.execDetached(["nmcli", "radio", "wifi", "off"])
                } else if (!root.tethered && root._weTurnedWifiOff) {
                    root._weTurnedWifiOff = false
                    Quickshell.execDetached(["nmcli", "radio", "wifi", "on"])
                }
            }
        }
    }

    Timer {
        interval: 5000
        repeat: true
        triggeredOnStart: true
        running: root.tetherWifiOff
        onTriggered: if (!tetherProc.running) tetherProc.running = true
    }
    onTetherWifiOffChanged: if (!root.tetherWifiOff) root._weTurnedWifiOff = false
}
