pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io

// Omarchy's own menu (setup, appearance, install, update, toggles, …) made
// available to the launcher. Read from Omarchy's menu definition; entries that
// drive Omarchy's own shell (omarchy-shell / omarchy-bar / omarchy-menu, which
// Lickintosh replaces) are left out, and "when" conditions are honoured.
Singleton {
    id: root

    reloadableId: "omarchyMenu"

    readonly property string menuFile: (Quickshell.env("OMARCHY_PATH") || "/usr/share/omarchy") + "/default/omarchy/omarchy-menu.jsonc"
    readonly property var categoryKeys: ["setup", "appearance", "install", "remove", "update", "trigger", "learn", "system"]

    property var all: []          // every runnable entry (before "when" checks)
    property var hidden: ({})     // keys whose "when" condition is currently false
    property var categories: []   // [{ key, label }]

    readonly property var entries: root.all.filter(function(e) { return !root.hidden[e.key] })

    function refresh() {
        if (root.all.length === 0) return
        var lines = []
        for (var i = 0; i < root.all.length; i++) {
            var e = root.all[i]
            if (e.when) lines.push("if ( " + e.when + " ) >/dev/null 2>&1; then :; else echo '" + e.key + "'; fi")
        }
        whenProc.command = ["bash", "-c", lines.join("\n")]
        whenProc.running = true
    }

    function run(entry) {
        Quickshell.execDetached(["bash", "-c", entry.action])
    }

    FileView {
        id: menuView
        path: root.menuFile
        onLoaded: root._parse(menuView.text())
    }

    function _parse(text) {
        var map = {}
        var lines = text.split("\n")
        var re = /^\s*"([a-z0-9_.\-]+)":\s*(\{.*\}),?\s*$/
        for (var i = 0; i < lines.length; i++) {
            var m = re.exec(lines[i])
            if (!m) continue
            try { map[m[1]] = JSON.parse(m[2]) } catch (e) {}
        }
        var out = []
        for (var key in map) {
            var d = map[key]
            if (!d.action || /omarchy-(shell|bar|menu)\b/.test(d.action)) continue
            var top = key.split(".")[0]
            if (root.categoryKeys.indexOf(top) === -1) continue
            var parts = key.split(".")
            var crumbs = []
            for (var n = 1; n < parts.length; n++) {
                var pk = parts.slice(0, n).join(".")
                if (map[pk] && map[pk].label) crumbs.push(map[pk].label)
            }
            var cat = map[top] ? map[top].label : top
            out.push({
                key: key,
                category: top,
                label: d.label,
                crumb: crumbs.join(" › "),
                search: (crumbs.join(" ") + " " + d.label + " " + (d.aliases ? d.aliases.join(" ") : "")).toLowerCase(),
                action: d.action,
                when: d.when || ""
            })
        }
        var cats = []
        for (var c = 0; c < root.categoryKeys.length; c++) {
            var ck = root.categoryKeys[c]
            if (map[ck]) cats.push({ key: ck, label: ck === "trigger" ? "Toggles & Tools" : map[ck].label })
        }
        root.categories = cats
        root.all = out
        root.refresh()
    }

    Process {
        id: whenProc
        stdout: StdioCollector {
            onStreamFinished: {
                var h = {}
                var keys = this.text.split("\n")
                for (var i = 0; i < keys.length; i++) if (keys[i]) h[keys[i]] = true
                root.hidden = h
            }
        }
    }
}
