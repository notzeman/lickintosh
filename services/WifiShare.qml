pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io

// Share a saved Wi-Fi network as a QR code (WIFI: payload phones understand).
// The password is read from NetworkManager, the QR image is written to
// $XDG_RUNTIME_DIR (RAM) and removed again when the share window closes.
Singleton {
    id: root

    reloadableId: "wifiShare"

    property bool shown: false
    property bool loading: false
    property var networks: []        // saved Wi-Fi profiles: [{ name, active }]
    property string profile: ""      // selected NetworkManager profile
    property string ssid: ""
    property string password: ""
    property string security: ""
    property string qrUrl: ""
    property string error: ""

    readonly property string qrFile: (Quickshell.env("XDG_RUNTIME_DIR") || "/tmp") + "/lickintosh-wifi-qr.png"

    function open() {
        root.shown = true
        root.profile = ""
        root.ssid = ""
        root.password = ""
        root.qrUrl = ""
        root.error = ""
        root.loading = true
        listProc.running = true
    }

    function close() {
        root.shown = false
        root.password = ""
        root.qrUrl = ""
        cleanup.running = true
    }

    function select(name) {
        root.profile = name
        root.qrUrl = ""
        root.error = ""
        root.loading = true
        secretProc.command = ["nmcli", "-s", "-g", "802-11-wireless.ssid,802-11-wireless-security.key-mgmt,802-11-wireless-security.psk", "connection", "show", name]
        secretProc.running = true
    }

    function _splitTerse(line) {
        var out = [], cur = ""
        for (var i = 0; i < line.length; i++) {
            var c = line[i]
            if (c === "\\" && i + 1 < line.length) { cur += line[i + 1]; i++ }
            else if (c === ":") { out.push(cur); cur = "" }
            else cur += c
        }
        out.push(cur)
        return out
    }

    function _esc(v) { return String(v).replace(/([\;,:"])/g, "\\$1") }

    Process {
        id: listProc
        command: ["nmcli", "-t", "-f", "NAME,TYPE,ACTIVE", "connection", "show"]
        stdout: StdioCollector {
            onStreamFinished: {
                var out = []
                var lines = this.text.split("\n")
                for (var i = 0; i < lines.length; i++) {
                    // nmcli -t escapes ':' inside fields as '\:'
                    var f = root._splitTerse(lines[i])
                    if (f.length < 3 || f[1] !== "802-11-wireless") continue
                    out.push({ name: f[0], active: f[2] === "yes" })
                }
                out.sort(function(a, b) { return (b.active ? 1 : 0) - (a.active ? 1 : 0) })
                root.networks = out
                root.loading = false
                if (out.length > 0 && out[0].active) root.select(out[0].name)
                else if (out.length === 0) root.error = "No saved Wi-Fi networks"
            }
        }
    }

    Process {
        id: secretProc
        stdout: StdioCollector {
            onStreamFinished: {
                var l = this.text.split("\n")
                root.ssid = (l[0] || root.profile).replace(/\\:/g, ":")
                root.security = l[1] || ""
                root.password = l[2] || ""
                var t = root.security === "" || root.security === "none" ? "nopass"
                      : (root.security.indexOf("wep") !== -1 ? "WEP" : "WPA")
                var payload = "WIFI:T:" + t + ";S:" + root._esc(root.ssid) + ";"
                            + (t === "nopass" ? "" : "P:" + root._esc(root.password) + ";") + ";"
                qrProc.command = ["qrencode", "-o", root.qrFile, "-s", "8", "-m", "2", "-l", "M", payload]
                qrProc.running = true
            }
        }
        onExited: function(code) {
            if (code !== 0) { root.loading = false; root.error = "Couldn't read this network's password" }
        }
    }

    Process {
        id: qrProc
        onExited: function(code) {
            root.loading = false
            if (code === 0) root.qrUrl = "file://" + root.qrFile + "?t=" + Date.now()
            else root.error = "Couldn't create the QR code"
        }
    }

    Process {
        id: cleanup
        command: ["rm", "-f", root.qrFile]
    }
}
