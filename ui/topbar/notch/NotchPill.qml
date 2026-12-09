import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import QtQuick.VectorImage
import Quickshell
import Quickshell.Services.Pipewire
import qs.components
import qs.services

Item {
    id: root
    property bool peek: false

    readonly property string kind: NotchState.primaryKind
    readonly property bool hasKind: root.kind !== "none"

    readonly property string themeDir: Quickshell.env("HOME") + "/.icons/MacTahoe/"

    readonly property bool themedGlyph: root.kind === "gamemode"

    // natural width of what's shown, so the island can size itself to fit
    readonly property real contentWidth: root.hasKind
        ? kindRow.implicitWidth + 20
        : idleNet.implicitWidth + 24

    // muted microphone indicator
    PwObjectTracker { objects: Pipewire.defaultAudioSource ? [Pipewire.defaultAudioSource] : [] }
    readonly property bool micMuted: !!(Pipewire.defaultAudioSource && Pipewire.defaultAudioSource.audio && Pipewire.defaultAudioSource.audio.muted)

    function _icon(k) {
        switch (k) {
            case "timer":          return "notch/clock.svg"
            case "stopwatch":      return "notch/clock.svg"
            case "alarm":          return "dropdown/clock.svg"
            case "notification":   return "notch/bell.svg"
            case "bluetooth":      return "bluetooth/bluetooth.svg"
            case "gamemode":       return root.themeDir + "actions/symbolic/gamepad-symbolic.svg"
            case "focus":          return "dnd.svg"
            case "capture-camera": return "notch/camera.svg"
            case "capture-mic":    return "notch/mic.svg"
            default:               return ""
        }
    }

    function _label(k) {
        switch (k) {
            case "media":          return MprisState.trackArtist ? (MprisState.trackTitle + " — " + MprisState.trackArtist) : MprisState.trackTitle
            case "timer":          return TimerState.formatRemaining(TimerState.remainingMs)
            case "stopwatch":      return StopwatchState.formatElapsed(StopwatchState.elapsedMs)
            case "alarm":          return "Alarme"
            case "notification":   return NotchState.topUrgent ? NotchState.topUrgent.title : I18n.tr("Notification")
            case "bluetooth":      return NotchState.topUrgent ? NotchState.topUrgent.title : I18n.tr("Bluetooth")
            case "gamemode":       return "Game Mode"
            case "focus":          return "Focus"
            case "capture-camera": return "Camera in use"
            case "capture-mic":    return "Micro actif"
            default:               return ""
        }
    }

    Row {
        id: idleNet
        anchors.centerIn: parent
        spacing: 8
        visible: !root.hasKind

        CFVI {
            visible: root.micMuted
            anchors.verticalCenter: parent.verticalCenter
            size: 12
            icon: "notch/mic-off.svg"
            color: "#ffffff"
        }
        CFVI {
            visible: KeepAwake.enabled
            anchors.verticalCenter: parent.verticalCenter
            size: 12
            icon: "notch/coffee.svg"
            color: "#ffffff"
        }

        Text {
            textFormat: Text.PlainText
            text: "↓ " + (root.peek ? NetSpeedState.down : NetSpeedState.downShort)
            color: "#FFFFFF"
            font.pixelSize: 11
            font.family: "SF Pro Text"
            font.features: { "tnum": 1 }
            renderType: Text.NativeRendering
        }
        Text {
            textFormat: Text.PlainText
            text: "↑ " + (root.peek ? NetSpeedState.up : NetSpeedState.upShort)
            color: "#B3FFFFFF"
            font.pixelSize: 11
            font.family: "SF Pro Text"
            font.features: { "tnum": 1 }
            renderType: Text.NativeRendering
        }
    }

    RowLayout {
        id: kindRow
        anchors.fill: parent
        anchors.leftMargin: 10
        anchors.rightMargin: 10
        spacing: 8
        visible: root.hasKind

        CFVI {
            visible: root.micMuted
            Layout.alignment: Qt.AlignVCenter
            Layout.preferredWidth: 12
            Layout.preferredHeight: 12
            size: 12
            icon: "notch/mic-off.svg"
            color: "#ffffff"
        }
        CFVI {
            visible: KeepAwake.enabled
            Layout.alignment: Qt.AlignVCenter
            Layout.preferredWidth: 12
            Layout.preferredHeight: 12
            size: 12
            icon: "notch/coffee.svg"
            color: "#ffffff"
        }

        Rectangle {
            visible: root.kind === "media"
            Layout.preferredWidth: 14
            Layout.preferredHeight: 14
            Layout.alignment: Qt.AlignVCenter
            radius: 3
            color: "#2A2A2A"
            clip: true
            Image {
                anchors.fill: parent
                source: MprisState.artUrl
                fillMode: Image.PreserveAspectCrop
                visible: MprisState.artUrl !== ""
            }
        }

        CFVI {
            visible: root.kind !== "media" && root.kind !== "none" && !root.themedGlyph
            Layout.alignment: Qt.AlignVCenter
            Layout.preferredWidth: 14
            Layout.preferredHeight: 14
            size: 14
            icon: root._icon(root.kind)
            colorized: root.kind === "focus"
            color: root.kind === "focus" ? "#BF8AFF" : "#ffffff"
        }

        VectorImage {
            visible: root.themedGlyph
            Layout.alignment: Qt.AlignVCenter
            Layout.preferredWidth: 14
            Layout.preferredHeight: 14
            source: root.themedGlyph ? "file://" + root._icon(root.kind) : ""
            preferredRendererType: VectorImage.CurveRenderer
            layer.enabled: true
            layer.effect: MultiEffect {
                brightness: 1.0
                colorization: 1.0
                colorizationColor: "#ffffff"
            }
        }

        Text {
            Layout.fillWidth: true
            Layout.alignment: Qt.AlignVCenter
            visible: root.peek
            text: root._label(root.kind)
            color: "#FFFFFF"
            font.pixelSize: 12
            font.family: "SF Pro Text"
            elide: Text.ElideRight
            renderType: Text.NativeRendering
        }

        Text {
            Layout.fillWidth: true
            Layout.alignment: Qt.AlignVCenter
            visible: !root.peek
            horizontalAlignment: Text.AlignHCenter
            textFormat: Text.PlainText
            text: "↓" + NetSpeedState.downShort + " ↑" + NetSpeedState.upShort
            color: "#E6FFFFFF"
            font.pixelSize: 10
            font.family: "SF Pro Text"
            font.features: { "tnum": 1 }
            elide: Text.ElideRight
            renderType: Text.NativeRendering
        }

        Row {
            id: wave
            visible: root.kind === "media"
            Layout.alignment: Qt.AlignVCenter
            Layout.preferredHeight: 14
            spacing: 2

            Repeater {
                model: [520, 380, 610, 440]

                delegate: Rectangle {
                    id: bar
                    required property var modelData

                    anchors.verticalCenter: parent.verticalCenter
                    width: 2.5
                    height: 4
                    radius: 1.25
                    color: "#FFFFFF"

                    SequentialAnimation on height {
                        running: wave.visible && !PowerSaver.lowPower
                        loops: Animation.Infinite
                        NumberAnimation { to: 14; duration: bar.modelData; easing.type: Easing.InOutSine }
                        NumberAnimation { to: 4; duration: bar.modelData; easing.type: Easing.InOutSine }
                    }
                }
            }
        }
    }
}
