pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    reloadableId: "keepAwake"

    property bool enabled: false

    // Time limit: 0 = stay awake until turned off.
    readonly property var presets: [5, 15, 30, 60, 0]
    property int minutes: 0
    property double deadline: 0          // ms since epoch, 0 = none
    property int remainingSec: 0

    function toggle() {
        root.enabled = !root.enabled
    }

    // Turn on (or restart) with a time limit in minutes (0 = no limit).
    function start(mins) {
        root.minutes = mins
        if (ShellConfig.ready) ShellConfig.options.session.keepAwakeMinutes = mins
        root.enabled = true
        root._arm()
    }

    function _arm() {
        root.deadline = (root.enabled && root.minutes > 0) ? Date.now() + root.minutes * 60000 : 0
        root._tick()
    }

    function _tick() {
        if (root.deadline <= 0) { root.remainingSec = 0; return }
        root.remainingSec = Math.max(0, Math.round((root.deadline - Date.now()) / 1000))
        if (root.remainingSec <= 0) root.enabled = false
    }

    Timer {
        interval: 1000
        repeat: true
        running: root.enabled && root.deadline > 0
        onTriggered: root._tick()
    }

    function _restore() {
        if (!ShellConfig.ready) return
        root.minutes = ShellConfig.options.session.keepAwakeMinutes
        // a timed session can't survive a restart; only "no limit" is restored
        root.enabled = ShellConfig.options.session.keepAwake && root.minutes === 0
    }

    onEnabledChanged: {
        if (ShellConfig.ready) ShellConfig.options.session.keepAwake = root.enabled
        root._arm()
    }

    // Hold a logind *idle* inhibitor while enabled: hypridle honours it (no
    // lock, screen-off or auto-suspend), but suspending on purpose (power
    // menu, systemctl suspend) still works. The
    // Wayland IdleInhibitor on the desktop layer stays as a second guard.
    Process {
        running: root.enabled
        command: ["systemd-inhibit", "--what=idle", "--who=Lickintosh", "--why=Keep Awake is on", "--mode=block", "sleep", "infinity"]
    }

    Component.onCompleted: root._restore()

    Connections {
        target: ShellConfig
        function onReadyChanged() { root._restore() }
    }
}
