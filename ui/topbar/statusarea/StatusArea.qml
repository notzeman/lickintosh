import QtQuick
import QtQuick.Layouts
import QtQuick.VectorImage
import QtQuick.Effects
import Quickshell
import qs.services
import qs.ui.topbar.statusarea.systemtray
import qs.ui.topbar.statusarea.volume
import qs.ui.topbar.statusarea.battery
import qs.ui.topbar.statusarea.bluetooth
import qs.ui.topbar.statusarea.wifi
import qs.ui.topbar.statusarea.clock

RowLayout {
    id: root
    spacing: 11
    signal toggleCC()
    signal toggleSpotlight()
    signal toggleAI()
    signal toggleNotifCenter()
    signal toggleWifi(int xPos)
    signal toggleBluetooth(int xPos)
    signal toggleBattery(int xPos)
    signal toggleVolume(int xPos)

    property var hostWindow: null
    property int notifUnreadCount: 0
    property real barWidth: 0
    property bool minimal: false

    // ---- Ordering -------------------------------------------------------
    // Every status icon has a key. The order comes from
    // ShellConfig.options.topbar.statusOrder; drag an icon sideways in the bar
    // to move it, the new order is saved there.
    readonly property var allKeys: ["btDevices", "volume", "battery", "bluetooth", "wifi", "spotlight", "controlCenter", "ai", "clock"]

    readonly property var order: {
        var saved = ShellConfig.options.topbar.statusOrder || []
        var out = []
        for (var i = 0; i < saved.length; i++) {
            if (root.allKeys.indexOf(saved[i]) !== -1 && out.indexOf(saved[i]) === -1) out.push(saved[i])
        }
        for (var j = 0; j < root.allKeys.length; j++) {
            if (out.indexOf(root.allKeys[j]) === -1) out.push(root.allKeys[j])
        }
        return out
    }

    function isShown(key) {
        var t = ShellConfig.options.topbar
        switch (key) {
            case "btDevices":     return !root.minimal
            case "volume":        return true
            case "battery":       return true
            case "bluetooth":     return !root.minimal && t.showBluetooth
            case "wifi":          return t.showWifi
            case "spotlight":     return !root.minimal && t.showSpotlight
            case "controlCenter": return t.showControlCenter
            case "ai":            return !root.minimal && t.showAI
            case "clock":         return t.clockVisible
        }
        return false
    }

    property string draggingKey: ""
    property int dropIndex: -1

    // Index in `order` that the dragged icon should be inserted before, given
    // its centre x (in otherControlsRow coordinates).
    function insertionIndex(key, centerX) {
        var idx = root.order.length
        for (var i = 0; i < slotRepeater.count; i++) {
            var s = slotRepeater.itemAt(i)
            if (!s || !s.visible || s.key === key) continue
            if (centerX < s.x + s.width / 2) { idx = i; break }
        }
        return idx
    }

    // What a click on each icon does (the grip MouseArea above every icon
    // receives the click so that it can also be dragged).
    function activate(key, item) {
        switch (key) {
            case "volume":        root.toggleVolume(item.mapToItem(null, 7, 0).x); break
            case "battery":       root.toggleBattery(item.mapToItem(null, 7, 0).x); break
            case "bluetooth":     root.toggleBluetooth(item.mapToItem(null, item.width, 0).x); break
            case "wifi":          root.toggleWifi(item.mapToItem(null, item.width, 0).x); break
            case "spotlight":     root.toggleSpotlight(); break
            case "controlCenter": root.toggleCC(); break
            case "ai":            root.toggleAI(); break
            case "clock":         root.toggleNotifCenter(); break
        }
    }

    function moveKey(key, beforeIndex) {
        var cur = root.order.slice()
        var from = cur.indexOf(key)
        if (from === -1) return
        var before = beforeIndex < cur.length ? cur[beforeIndex] : ""
        cur.splice(from, 1)
        var to = before === "" ? cur.length : cur.indexOf(before)
        if (to === -1) to = cur.length
        cur.splice(to, 0, key)
        if (JSON.stringify(cur) !== JSON.stringify(root.order))
            ShellConfig.options.topbar.statusOrder = cur
    }

    Item {
        id: systemTrayItem
        Layout.alignment: Qt.AlignVCenter
        implicitWidth:  systemTray.implicitWidth
        implicitHeight: systemTray.implicitHeight
        visible: !root.minimal && ShellConfig.options.topbar.showSystemTray && systemTray.implicitWidth > 0

        SystemTray {
            id: systemTray
            anchors.fill: parent
            hostWindow: root.hostWindow
            maxWidth: Math.max(60, root.barWidth / 2 - otherControlsRowItem.implicitWidth - root.spacing)
        }
    }

    Item {
        id: otherControlsRowItem
        Layout.alignment: Qt.AlignVCenter
        implicitWidth:  otherControlsRow.implicitWidth
        implicitHeight: otherControlsRow.implicitHeight

        RowLayout {
            id: otherControlsRow
            anchors.fill: parent
            spacing: 11

            Repeater {
                id: slotRepeater
                model: root.order

                delegate: Item {
                    id: slot
                    required property var modelData
                    required property int index
                    readonly property string key: slot.modelData

                    Layout.alignment: Qt.AlignVCenter
                    visible: root.isShown(slot.key)
                    implicitWidth:  loader.item ? loader.item.implicitWidth : 0
                    implicitHeight: loader.item ? loader.item.implicitHeight : 0

                    property real dragX: 0
                    readonly property bool dragging: root.draggingKey === slot.key
                    z: slot.dragging ? 10 : 0

                    // Insertion marker shown while another icon is dragged here.
                    Rectangle {
                        visible: root.draggingKey !== "" && !slot.dragging && root.dropIndex === slot.index
                        x: -root.spacing / 2 - 1
                        anchors.verticalCenter: parent.verticalCenter
                        width: 2
                        height: 14
                        radius: 1
                        color: "#ffffff"
                        opacity: 0.85
                    }

                    Loader {
                        id: loader
                        anchors.fill: parent
                        sourceComponent: {
                            switch (slot.key) {
                                case "btDevices":     return btDevicesComp
                                case "volume":        return volumeComp
                                case "battery":       return batteryComp
                                case "bluetooth":     return bluetoothComp
                                case "wifi":          return wifiComp
                                case "spotlight":     return spotlightComp
                                case "controlCenter": return ccComp
                                case "ai":            return aiComp
                                case "clock":         return clockComp
                            }
                            return null
                        }
                        transform: Translate { x: slot.dragX }
                        opacity: slot.dragging ? 0.75 : 1
                    }

                    // Sits on top of the icon and owns the mouse: a click opens
                    // the icon's panel (via root.activate), a sideways drag past
                    // a few pixels moves the icon instead.
                    MouseArea {
                        id: grip
                        anchors.fill: parent
                        anchors.margins: -4
                        z: 20
                        enabled: slot.key !== "btDevices"
                        acceptedButtons: Qt.LeftButton
                        cursorShape: slot.dragging ? Qt.ClosedHandCursor : Qt.PointingHandCursor

                        property real pressX: 0
                        property bool moved: false

                        onPressed: function(mouse) {
                            grip.pressX = mapToItem(otherControlsRow, mouse.x, mouse.y).x
                            grip.moved = false
                        }
                        onPositionChanged: function(mouse) {
                            if (!grip.pressed) return
                            var dx = mapToItem(otherControlsRow, mouse.x, mouse.y).x - grip.pressX
                            if (!grip.moved && Math.abs(dx) < 6) return
                            if (!grip.moved) {
                                grip.moved = true
                                root.draggingKey = slot.key
                            }
                            slot.dragX = dx
                            root.dropIndex = root.insertionIndex(slot.key, slot.x + slot.width / 2 + slot.dragX)
                        }
                        onReleased: {
                            if (!grip.moved) return
                            var idx = root.insertionIndex(slot.key, slot.x + slot.width / 2 + slot.dragX)
                            slot.dragX = 0
                            root.draggingKey = ""
                            root.dropIndex = -1
                            root.moveKey(slot.key, idx)
                        }
                        onCanceled: {
                            slot.dragX = 0
                            root.draggingKey = ""
                            root.dropIndex = -1
                        }
                        onClicked: {
                            if (!grip.moved) root.activate(slot.key, slot)
                        }
                    }
                }
            }
        }
    }

    // ---- Icons ----------------------------------------------------------

    Component {
        id: btDevicesComp
        BTDeviceTray {}
    }

    Component {
        id: volumeComp
        Volume {
            onToggleVolume: (x) => root.toggleVolume(x)
        }
    }

    Component {
        id: batteryComp
        Battery {
            onToggleBattery: (x) => root.toggleBattery(x)
        }
    }

    Component {
        id: bluetoothComp
        Bluetooth {
            id: btIcon
            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: root.toggleBluetooth(btIcon.mapToItem(null, btIcon.width, 0).x)
            }
        }
    }

    Component {
        id: wifiComp
        Wifi {
            id: wifiIcon
            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: root.toggleWifi(wifiIcon.mapToItem(null, wifiIcon.width, 0).x)
            }
        }
    }

    Component {
        id: spotlightComp
        Item {
            id: spotlightBtn
            implicitWidth: 16
            implicitHeight: 16
            property bool hovered: false

            VectorImage {
                anchors.fill: parent
                source: Qt.resolvedUrl(Quickshell.shellDir + "/assets/icons/search.svg")
                preferredRendererType: VectorImage.CurveRenderer
                layer.enabled: true
                layer.effect: MultiEffect {
                    colorization: 1
                    colorizationColor: spotlightBtn.hovered ? "#AAAAAA" : "#FFFFFF"
                }
            }

            MouseArea {
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onEntered: spotlightBtn.hovered = true
                onExited:  spotlightBtn.hovered = false
                onClicked: root.toggleSpotlight()
            }
        }
    }

    Component {
        id: ccComp
        MouseArea {
            implicitWidth: 14
            implicitHeight: 14
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: root.toggleCC()

            VectorImage {
                anchors.centerIn: parent
                width: 14
                height: 14
                source: Qt.resolvedUrl(Quickshell.shellDir + "/assets/icons/control-center.svg")
                preferredRendererType: VectorImage.CurveRenderer
                layer.enabled: true
                layer.effect: MultiEffect {
                    colorization: 1
                    colorizationColor: parent.containsMouse ? "#AAAAAA" : "#FFFFFF"
                }
            }
        }
    }

    Component {
        id: aiComp
        Item {
            id: aiBtn
            implicitWidth: 16
            implicitHeight: 16
            property bool hovered: false

            VectorImage {
                anchors.fill: parent
                source: Qt.resolvedUrl(Quickshell.shellDir + "/assets/icons/ai.svg")
                preferredRendererType: VectorImage.CurveRenderer
            }

            MouseArea {
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onEntered: aiBtn.hovered = true
                onExited:  aiBtn.hovered = false
                onClicked: root.toggleAI()
            }
        }
    }

    Component {
        id: clockComp
        Item {
            id: _clockWrap
            implicitWidth:  _clock.implicitWidth + (_badge.visible ? _badge.width + 4 : 0)
            implicitHeight: _clock.implicitHeight

            Clock {
                id: _clock
            }

            Rectangle {
                id: _badge
                anchors.left:           _clock.right
                anchors.leftMargin:     4
                anchors.verticalCenter: _clock.verticalCenter
                width:   Math.max(16, _badgeTxt.implicitWidth + 8)
                height:  16
                radius:  8
                color:   "#FF453A"
                visible: root.notifUnreadCount > 0 && ShellConfig.options.topbar.clockBadgeVisible

                Text {
                    id: _badgeTxt
                    anchors.centerIn: parent
                    text:           root.notifUnreadCount > 99 ? "99+" : root.notifUnreadCount.toString()
                    font.pixelSize: 10
                    font.weight:    Font.Bold
                    font.family:    "SF Pro Text"
                    color:          "#fff"
                    renderType:     Text.NativeRendering
                }
            }

            MouseArea {
                anchors.fill: parent
                hoverEnabled: true
                cursorShape:  Qt.PointingHandCursor
                onClicked:    root.toggleNotifCenter()
                onEntered:    _clock.color = Qt.rgba(1, 1, 1, 0.70)
                onExited:     _clock.color = "#FFFFFF"
            }
        }
    }
}
