pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io

// Shared network throughput sampler (bytes/s summed over all non-loopback
// interfaces). Used by the Dynamic Island and the Control Center tile.
Singleton {
    id: root

    reloadableId: "netSpeedState"

    property real downBps: 0
    property real upBps: 0

    readonly property string down: root.fmt(root.downBps)
    readonly property string up: root.fmt(root.upBps)
    readonly property string downShort: root.fmtShort(root.downBps)
    readonly property string upShort: root.fmtShort(root.upBps)

    property real _lastRx: -1
    property real _lastTx: -1
    property real _lastAt: 0

    function fmt(bytes) {
        if (!isFinite(bytes) || bytes < 0) return "0 B/s"
        if (bytes >= 1048576) return (bytes / 1048576).toFixed(1) + " MB/s"
        if (bytes >= 1024) return (bytes / 1024).toFixed(1) + " KB/s"
        return Math.round(bytes) + " B/s"
    }

    function fmtShort(bytes) {
        if (!isFinite(bytes) || bytes < 0) return "0K"
        if (bytes >= 1048576) {
            var m = bytes / 1048576
            return (m >= 10 ? Math.round(m) : m.toFixed(1)) + "M"
        }
        var k = bytes / 1024
        return (k >= 10 ? Math.round(k) : k.toFixed(1)) + "K"
    }

    Process {
        id: netDev
        command: ["cat", "/proc/net/dev"]
        stdout: StdioCollector {
            onStreamFinished: root.sample(this.text)
        }
    }

    function sample(text) {
        if (!text) return
        var now = Date.now()
        var rx = 0, tx = 0
        var lines = text.trim().split("\n")
        for (var i = 2; i < lines.length; i++) {
            var parts = lines[i].trim().split(/\s+/)
            if (!parts[0] || parts[0] === "lo:") continue
            rx += Number(parts[1]) || 0
            tx += Number(parts[9]) || 0
        }
        if (root._lastRx >= 0 && root._lastAt > 0) {
            var dt = Math.max(0.25, (now - root._lastAt) / 1000)
            root.downBps = Math.max(0, (rx - root._lastRx) / dt)
            root.upBps = Math.max(0, (tx - root._lastTx) / dt)
        }
        root._lastRx = rx
        root._lastTx = tx
        root._lastAt = now
    }

    Timer {
        interval: PowerSaver.lowPower ? 5000 : 1000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: netDev.running = true
    }
}
