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
