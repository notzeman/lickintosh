import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import qs.services
import qs.components.glass

// Compact workspace menu used at the far left of the top bar.
Row {
    id: root
    spacing: 5

    property var workspaces: []
    property int focused: 1
    // 5 by default; grows to the highest workspace that has windows or is
    // focused (6, 7, … up to 10 for Super+0), and shrinks back when it empties.
    readonly property int minCount: 5
    readonly property int maxCount: 10
    readonly property int workspaceCount: {
        var hi = Math.max(root.minCount, root.focused)
        for (var i = 0; i < root.workspaces.length; i++) {
            var w = root.workspaces[i]
            if (w.id > 0 && w.windows > 0) hi = Math.max(hi, w.id)
        }
        return Math.min(root.maxCount, hi)
    }

    Process {
        id: _workspaces
        command: ["hyprctl", "workspaces", "-j"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    root.workspaces = JSON.parse(text)
                } catch (e) {
                    root.workspaces = []
                }
            }
        }
    }

    Process {
        id: _active
        command: ["hyprctl", "activeworkspace", "-j"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    root.focused = JSON.parse(text).id
                } catch (e) {}
            }
        }
    }

    Connections {
        target: WorkspaceWatcher
        function onChanged() {
            _workspaces.running = true
            _active.running = true
        }
    }

    Component.onCompleted: {
        _workspaces.running = true
        _active.running = true
    }

    function isUsed(id) {
        for (var i = 0; i < root.workspaces.length; i++) {
            if (root.workspaces[i].id === id) return true
        }
        return false
    }

    Repeater {
        model: root.workspaceCount

        delegate: BoxGlass {
            id: pill
            required property int index
            readonly property int id: index + 1
            readonly property bool active: root.focused === id
            readonly property bool used: root.isUsed(id)

            width: 18
            height: 18
            radius: 7
            // fallback tint when glass is unavailable (plain/flat themes)
            color: active ? "#ffffff" : (used ? "#40ffffff" : "#18ffffff")
            light: "#50ffffff"
            opacity: active || used ? 1 : 0.7

            // tint layered over the glass: solid-ish white for the focused
            // workspace, a faint frost for occupied ones
            Rectangle {
                anchors.fill: parent
                radius: pill.radius
                color: pill.active ? "#E6ffffff" : (pill.used ? "#22ffffff" : "transparent")
                Behavior on color { ColorAnimation { duration: 160; easing.type: Easing.OutCubic } }
            }

            Text {
                anchors.centerIn: parent
                text: pill.id
                color: pill.active ? "#0b0b0b" : "#ffffff"
                font.family: "SF Pro Text"
                font.pixelSize: 9
                font.weight: Font.DemiBold
                renderType: Text.NativeRendering
            }

            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: Hyprland.dispatch('hl.dsp.focus({ workspace = ' + pill.id + ' })')
            }
        }
    }
}
