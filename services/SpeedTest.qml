pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io

// Internet speed test using Cloudflare's public speed-test endpoints
// (speed.cloudflare.com). Runs only when start() is called: ping, then a
// ~8 s download and a ~10 s upload, reported as they finish.
Singleton {
    id: root

    reloadableId: "speedTest"

    property bool running: false
    property string phase: ""          // "ping" | "download" | "upload" | ""
    property real pingMs: -1
    property real downMbps: -1
    property real upMbps: -1
    property string error: ""
    property bool hasResult: root.downMbps >= 0

    function fmt(mbps) {
        if (mbps < 0) return "–"
        return (mbps >= 100 ? Math.round(mbps) : mbps.toFixed(1)) + " Mbps"
    }

    function start() {
        if (root.running) return
        root.pingMs = -1
        root.downMbps = -1
        root.upMbps = -1
        root.error = ""
        root.phase = "ping"
        root.running = true
        proc.running = true
    }

    function cancel() {
        proc.running = false
    }

    // forget results (called when the Wi-Fi panel closes)
    function reset() {
        proc.running = false
        root.pingMs = -1
        root.downMbps = -1
        root.upMbps = -1
        root.error = ""
        root.phase = ""
    }

    Process {
        id: proc
        command: ["sh", "-c",
            "U='https://speed.cloudflare.com'; " +
            // ping: best of 4 time-to-first-byte minus handshake
            "best=''; for i in 1 2 3 4; do " +
            "  t=$(curl -s -o /dev/null --max-time 5 -w '%{time_pretransfer} %{time_starttransfer}' \"$U/__down?bytes=0\") || continue; " +
            "  ms=$(echo \"$t\" | awk '{printf \"%.1f\", ($2-$1)*1000}'); " +
            "  if [ -z \"$best\" ] || awk \"BEGIN{exit !($ms < $best)}\"; then best=$ms; fi; " +
            "done; [ -n \"$best\" ] || { echo 'error offline'; exit 1; }; echo \"ping $best\"; " +
            "echo 'phase download'; " +
            // download: repeat 25 MB fetches (Cloudflare caps a request at 50 MB) for ~8 s
            "s0=$(date +%s.%N); tot=0; while :; do " +
            "  b=$(curl -s -o /dev/null --max-time 10 -w '%{size_download}' \"$U/__down?bytes=25000000\") || break; " +
            "  tot=$((tot + ${b%.*})); el=$(awk \"BEGIN{print $(date +%s.%N) - $s0}\"); " +
            "  awk \"BEGIN{exit !($el > 8)}\" && break; " +
            "done; el=$(awk \"BEGIN{print $(date +%s.%N) - $s0}\"); " +
            "echo \"down $(awk \"BEGIN{printf \\\"%.0f\\\", $tot / $el}\")\"; " +
            "echo 'phase upload'; " +
            "u=$(head -c 40000000 /dev/zero | curl -s -o /dev/null --max-time 10 -w '%{speed_upload}' --data-binary @- \"$U/__up\"); echo \"up $u\""
        ]
        stdout: SplitParser {
            onRead: function(line) {
                var p = line.trim().split(" ")
                if (p[0] === "ping") root.pingMs = Number(p[1])
                else if (p[0] === "phase") root.phase = p[1]
                else if (p[0] === "down") root.downMbps = Number(p[1]) * 8 / 1e6
                else if (p[0] === "up") root.upMbps = Number(p[1]) * 8 / 1e6
                else if (p[0] === "error") root.error = "No connection"
            }
        }
        onExited: {
            root.running = false
            root.phase = ""
        }
    }
}
