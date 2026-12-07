pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root
    property string query: ""
    property var favIds: []
    readonly property string favPath: Quickshell.env("HOME") + "/.config/quickshell/omnitrix/favorites.json"

    readonly property var all: {
        var seen = {}, out = []
        var src = DesktopEntries.applications.values
        for (var i = 0; i < src.length; i++) {
            var e = src[i]
            if (e.noDisplay) continue
            var k = (e.name || "").toLowerCase()
            if (!k || seen[k]) continue
            seen[k] = 1
            out.push(e)
        }
        out.sort(function(a, b) { return a.name.localeCompare(b.name) })
        return out
    }

    readonly property var filtered: {
        var q = query.trim().toLowerCase()
        if (q === "") return all
        var scored = []
        for (var i = 0; i < all.length; i++) {
            var e = all[i]
            var n = (e.name || "").toLowerCase()
            var s = -1
            var p = n.indexOf(q)
            if (p === 0) s = 0
            else if (p > 0) s = 1
            else {
                var kw = ""
                try { kw = e.keywords ? e.keywords.join(" ") : "" } catch (err) {}
                var extra = ((e.genericName || "") + " " + (e.comment || "") + " " + kw).toLowerCase()
                if (extra.indexOf(q) >= 0) s = 2
            }
            if (s >= 0) scored.push({ e: e, s: s, i: i })
        }
        scored.sort(function(a, b) { return (a.s - b.s) || (a.i - b.i) })
        return scored.map(function(x) { return x.e })
    }

    readonly property var favorites: {
        var byId = {}
        var src = DesktopEntries.applications.values
        for (var i = 0; i < src.length; i++) byId[src[i].id] = src[i]
        var out = []
        for (var j = 0; j < favIds.length; j++) {
            if (byId[favIds[j]]) out.push(byId[favIds[j]])
        }
        return out
    }

    function isFav(e) { return !!e && favIds.indexOf(e.id) >= 0 }

    function toggleFav(e) {
        if (!e) return
        var a = favIds.slice()
        var i = a.indexOf(e.id)
        if (i >= 0) a.splice(i, 1)
        else a.push(e.id)
        favIds = a
        writer.command = ["sh", "-c", "printf '%s' \"$1\" > \"$2\"", "sh", JSON.stringify(a), favPath]
        writer.running = true
    }

    Process { id: writer }

    FileView {
        path: root.favPath
        printErrors: false
        onLoaded: {
            try {
                var a = JSON.parse(text())
                var out = []
                for (var i = 0; i < a.length; i++) if (typeof a[i] === "string" && a[i] !== "") out.push(a[i])
                root.favIds = out
            } catch (e) {}
        }
    }
}
