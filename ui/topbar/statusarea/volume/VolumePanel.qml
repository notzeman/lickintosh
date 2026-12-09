import QtQuick
import QtQuick.Layouts
import QtQuick.VectorImage
import Quickshell.Services.Pipewire
import qs.components
import qs.services

Item {
    id: root
    signal closeRequested()
    property bool needsKeyboard: false
    implicitHeight: content.implicitHeight + 24

    readonly property var sink: Pipewire.defaultAudioSink
    readonly property var outputs: {
        var list = []
        var nodes = Pipewire.nodes.values
        for (var i = 0; i < nodes.length; i++) {
            var n = nodes[i]
            if (n.audio && !n.isStream && n.isSink) {
                list.push(n)
            }
        }
        return list
    }

    // microphone / input side
    readonly property var source: Pipewire.defaultAudioSource
    readonly property var inputs: {
        var list = []
        var nodes = Pipewire.nodes.values
        for (var i = 0; i < nodes.length; i++) {
            var n = nodes[i]
            if (n.audio && !n.isStream && !n.isSink) list.push(n)
        }
        return list
    }
    readonly property real micVolume: {
        const v = root.source && root.source.audio ? Number(root.source.audio.volume) : 0
        return isFinite(v) ? Math.max(0, Math.min(1, v)) : 0
    }
    readonly property bool micMuted: !!(root.source && root.source.audio && root.source.audio.muted)

    function toggleMicMute() {
        if (root.source && root.source.audio) root.source.audio.muted = !root.source.audio.muted
    }
    function setMicVolume(v) {
        if (root.source && root.source.audio) {
            root.source.audio.muted = false
            root.source.audio.volume = v
        }
    }

    PwObjectTracker {
        objects: [root.sink, root.source]
    }

    readonly property real volume: {
        const v = root.sink && root.sink.audio ? Number(root.sink.audio.volume) : 0
        return isFinite(v) ? Math.max(0, Math.min(1, v)) : 0
    }
    readonly property bool muted: {
        return !!(root.sink && root.sink.audio && root.sink.audio.muted)
    }

    function volumeIconName() {
        if (root.muted || root.volume === 0) return "audio-volume-0.svg"
        if (root.volume < 0.33) return "audio-volume-1.svg"
        if (root.volume < 0.66) return "audio-volume-2.svg"
        return "audio-volume-3.svg"
    }

    function toggleMute() {
        if (root.sink && root.sink.audio) {
            root.sink.audio.muted = !root.sink.audio.muted
        }
    }

    function setVolume(v) {
        if (root.sink && root.sink.audio) {
            root.sink.audio.muted = false
            root.sink.audio.volume = v
        }
    }

    function setDefaultOutput(node) {
        Pipewire.preferredDefaultAudioSink = node
    }

    function outputLabel(node) {
        if (node.description && node.description.length > 0) return node.description
        if (node.nickname && node.nickname.length > 0) return node.nickname
        return node.name
    }

    ColumnLayout {
        id: content
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.leftMargin: 16
        anchors.rightMargin: 16
        anchors.topMargin: 12
        spacing: 12

        CFText {
            text: I18n.tr("Sound")
            font.pixelSize: 15
            font.weight: Font.Bold
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: 10

            Item {
                width: 18
                height: 18
                Layout.alignment: Qt.AlignVCenter

                VectorImage {
                    anchors.fill: parent
                    source: "../../../../assets/icons/volume/" + root.volumeIconName()
                    preferredRendererType: VectorImage.CurveRenderer
                }

                MouseArea {
                    anchors.fill: parent
                    anchors.margins: -4
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.toggleMute()
                }
            }

            CFSlider {
                id: volSlider
                Layout.fillWidth: true
                from: 0
                to: 1
                stepSize: 0.01
                value: root.volume
                onMoved: root.setVolume(value)
            }

            Item {
                width: 18
                height: 18
                Layout.alignment: Qt.AlignVCenter

                VectorImage {
                    anchors.fill: parent
                    source: "../../../../assets/icons/volume/audio-volume-3.svg"
                    preferredRendererType: VectorImage.CurveRenderer
                }
            }
        }

        Rectangle {
            Layout.fillWidth: true
            height: 1
            color: "#20ffffff"
        }

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 6

            CFText {
                text: I18n.tr("Output")
                gray: true
                font.pixelSize: 11
                font.weight: Font.Bold
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 2

                Repeater {
                    model: root.outputs

                    Rectangle {
                        id: outputRow
                        Layout.fillWidth: true
                        height: 40
                        radius: 8
                        color: outputMouse.containsMouse ? "#14ffffff" : "transparent"

                        Behavior on color {
                            ColorAnimation { duration: 150 }
                        }

                        readonly property bool isActive: root.sink && modelData.id === root.sink.id

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: 12
                            anchors.rightMargin: 12
                            spacing: 10

                            Rectangle {
                                width: 28
                                height: 28
                                radius: 14
                                color: outputRow.isActive ? Theme.accent : "transparent"
                                Layout.alignment: Qt.AlignVCenter

                                Behavior on color {
                                    ColorAnimation { duration: 200 }
                                }

                                VectorImage {
                                    anchors.centerIn: parent
                                    width: 16
                                    height: 16
                                    source: "../../../../assets/icons/volume/audio-volume-3.svg"
                                    preferredRendererType: VectorImage.CurveRenderer
                                }
                            }

                            CFText {
                                text: root.outputLabel(modelData)
                                font.pixelSize: 13
                                Layout.alignment: Qt.AlignVCenter
                                elide: Text.ElideRight
                                Layout.fillWidth: true
                            }
                        }

                        MouseArea {
                            id: outputMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.setDefaultOutput(modelData)
                        }
                    }
                }
            }
        }


        Rectangle {
            Layout.fillWidth: true
            height: 1
            color: "#20ffffff"
        }

        // ---- Input (microphone) --------------------------------------------
        ColumnLayout {
            Layout.fillWidth: true
            spacing: 8

            CFText {
                text: "Input"
                gray: true
                font.pixelSize: 11
                font.weight: Font.Bold
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: 10

                Item {
                    width: 18
                    height: 18
                    Layout.alignment: Qt.AlignVCenter
                    CFVI {
                        anchors.fill: parent
                        size: 18
                        icon: root.micMuted ? "notch/mic-off.svg" : "notch/mic.svg"
                        color: root.micMuted ? "#ff453a" : "#ffffff"
                    }
                    MouseArea {
                        anchors.fill: parent
                        anchors.margins: -4
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.toggleMicMute()
                    }
                }

                CFSlider {
                    Layout.fillWidth: true
                    from: 0
                    to: 1
                    stepSize: 0.01
                    enabled: !!root.source
                    opacity: root.micMuted ? 0.5 : 1
                    value: root.micVolume
                    onMoved: root.setMicVolume(value)
                }

                CFText {
                    Layout.preferredWidth: 36
                    horizontalAlignment: Text.AlignRight
                    text: root.micMuted ? "Muted" : Math.round(root.micVolume * 100) + "%"
                    font.pixelSize: 11
                    gray: true
                }
            }

            // live mic level, so you can see the mic is picking something up
            PwNodePeakMonitor {
                id: micPeak
                node: root.source
                enabled: !!root.source && !root.micMuted
            }
            Item {
                Layout.fillWidth: true
                Layout.leftMargin: 28
                Layout.rightMargin: 46
                height: 6
                property real level: 0
                Rectangle {
                    anchors.fill: parent
                    radius: 3
                    color: "#1fffffff"
                }
                Rectangle {
                    height: parent.height
                    radius: 3
                    width: parent.width * Math.min(1, Math.sqrt(micPeak.enabled ? micPeak.peak : 0))
                    color: (micPeak.peak > 0.7) ? "#ff9f0a" : "#30d158"
                    Behavior on width { NumberAnimation { duration: 80 } }
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 2

                Repeater {
                    model: root.inputs

                    Rectangle {
                        id: inputRow
                        required property var modelData
                        Layout.fillWidth: true
                        height: 40
                        radius: 8
                        color: inputMouse.containsMouse ? "#14ffffff" : "transparent"
                        Behavior on color { ColorAnimation { duration: 150 } }

                        readonly property bool isActive: root.source && inputRow.modelData.id === root.source.id

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: 12
                            anchors.rightMargin: 12
                            spacing: 10

                            Rectangle {
                                width: 28
                                height: 28
                                radius: 14
                                color: inputRow.isActive ? Theme.accent : "transparent"
                                Layout.alignment: Qt.AlignVCenter
                                Behavior on color { ColorAnimation { duration: 200 } }
                                CFVI {
                                    anchors.centerIn: parent
                                    size: 15
                                    icon: "notch/mic.svg"
                                    color: "#ffffff"
                                }
                            }

                            CFText {
                                text: root.outputLabel(inputRow.modelData)
                                font.pixelSize: 13
                                Layout.alignment: Qt.AlignVCenter
                                elide: Text.ElideRight
                                Layout.fillWidth: true
                            }
                        }

                        MouseArea {
                            id: inputMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: Pipewire.preferredDefaultAudioSource = inputRow.modelData
                        }
                    }
                }
            }
        }

        Rectangle {
            Layout.fillWidth: true
            height: 1
            color: "#20ffffff"
        }

        MouseArea {
            Layout.fillWidth: true
            height: 24
            cursorShape: Qt.PointingHandCursor
            onClicked: {
                SettingsLauncher.open("GeneralPage")
                root.closeRequested()
            }

            CFText {
                anchors.verticalCenter: parent.verticalCenter
                text: I18n.tr("Sound Settings...")
                font.pixelSize: 13
            }
        }
    }
}
