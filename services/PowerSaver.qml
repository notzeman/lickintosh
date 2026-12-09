pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io

// Low-power detection for the glass renderer.
// lowPower is true when the firmware platform profile is "low-power"
// (TLP / Fn power keys set this) or power-profiles-daemon reports
// "power-saver". In low power the glass drops live window capture and
// renders from the static wallpaper only.
Singleton {
    id: root

    reloadableId: "powerSaver"

    property string platformProfile: ""
    readonly property bool lowPower: root.platformProfile === "low-power"
                                     || root.platformProfile === "quiet"
                                     || ShellConfig.powerProfile === "power-saver"

    // Hyprland: no blur, shadows or animations while in low power; restored by
    // reloading the config when leaving it (unless Game Mode wants them off).
    Process {
        id: _hyprLow
        command: ["hyprctl", "eval", "hl.config({ animations = { enabled = false }, decoration = { shadow = { enabled = false }, blur = { enabled = false } } })"]
    }
    Process {
        id: _hyprRestore
        command: ["hyprctl", "reload"]
    }
    property bool _applied: false
    onLowPowerChanged: root._apply()
    function _apply() {
        if (root.lowPower && !root._applied) { root._applied = true; _hyprLow.running = true }
        else if (!root.lowPower && root._applied) { root._applied = false; if (!GameMode.enabled) _hyprRestore.running = true }
    }

    Process {
        id: readProfile
        command: ["cat", "/sys/firmware/acpi/platform_profile"]
        stdout: StdioCollector {
            onStreamFinished: root.platformProfile = this.text.trim()
        }
    }

    Timer {
        interval: 4000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: readProfile.running = true
    }
}
