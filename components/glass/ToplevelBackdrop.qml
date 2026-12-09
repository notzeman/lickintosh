import QtQuick
import Quickshell
import Quickshell.Hyprland
import qs.services

// Liquid-glass backdrop for an ordinary app window (FloatingWindow), e.g. the
// Settings window. Shell overlays know where they sit from their anchors; a
// normal window doesn't, so its on-screen position is taken from Hyprland.
// The window's own class is excluded from capture so it never refracts itself.
LiquidGlassBackdrop {
    id: root

    readonly property var win: QsWindow.window
    readonly property var scr: win ? win.screen : null
    property string windowClass: "org.quickshell"
    property int borderSize: 1

    readonly property var toplevel: {
        var list = Hyprland.toplevels.values
        var t = root.win ? root.win.title : ""
        for (var i = 0; i < list.length; i++) {
            var o = list[i].lastIpcObject
            if (o && o["class"] === root.windowClass && o.title === t) return list[i]
        }
        return null
    }
    readonly property var ipc: root.toplevel ? root.toplevel.lastIpcObject : null
    readonly property var monitorIpc: root.toplevel && root.toplevel.monitor ? root.toplevel.monitor.lastIpcObject : null

    wallpaperPath: GlassWallpaper.path
    screenSize: scr ? Qt.size(scr.width, scr.height) : Qt.size(1, 1)
    monitorName: scr ? scr.name : ""
    windowPosition: (root.ipc && root.ipc.at)
        ? Qt.point(root.ipc.at[0] - (root.monitorIpc ? root.monitorIpc.x : 0) + root.borderSize,
                   root.ipc.at[1] - (root.monitorIpc ? root.monitorIpc.y : 0) + root.borderSize)
        : Qt.point(0, 0)
    ready: !Theme.plainSurfaces
    captureInterval: PowerSaver.lowPower ? 1000 : 120
    captureWindows: ShellConfig.options.glass.captureWindows && !PowerSaver.lowPower
    windowOpacity: ShellConfig.options.glass.windowOpacity
    windowOpacityByClass: {
        var m = {}
        var src = ShellConfig.options.glass.windowOpacityByClass || {}
        for (var k in src) m[k] = src[k]
        m[root.windowClass] = 0          // never capture ourselves
        return m
    }

    // follow the window when it is moved
    Timer {
        interval: 250
        running: true
        repeat: true
        onTriggered: Hyprland.refreshToplevels()
    }

    onWinChanged: if (win) GlassRegistry.register(win, root)
    Component.onCompleted: if (win) GlassRegistry.register(win, root)
    Component.onDestruction: GlassRegistry.unregister(root)
}
