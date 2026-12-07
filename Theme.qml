pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root
    readonly property string home: Quickshell.env("HOME")
    readonly property string font: "Space Grotesk"
    property var mapA: ({})   // omnitrix's own full palette
    property var mapB: ({})   // existing desk colors (fallback source)
    readonly property var map: {
        var m = {}, k
        for (k in mapB) m[k] = mapB[k]
        for (k in mapA) m[k] = mapA[k]
        return m
    }

    function norm(k) { return k.toLowerCase().replace(/_/g, "").replace(/^m3/, "") }
    function has(n) { return !!map[norm(n)] }
    function g(name, fb) { var v = map[norm(name)]; return v ? v : fb }
    function mix(a, b, t) {
        return Qt.rgba(a.r + (b.r - a.r) * t, a.g + (b.g - a.g) * t, a.b + (b.b - a.b) * t, a.a + (b.a - a.a) * t)
    }
    function isHex(v) { return typeof v === "string" && /^#?[0-9a-fA-F]{6,8}$/.test(v) }
    function walk(o, m) {
        for (var k in o) {
            var v = o[k]
            if (isHex(v)) m[norm(k)] = (v.charAt(0) === "#" ? v : "#" + v)
            else if (v && typeof v === "object" && k !== "light") walk(v, m)
        }
    }
    function parseText(t) {
        var m = {}
        var s = t.trim()
        try {
            if (s.charAt(0) === "{") walk(JSON.parse(s), m)
            else {
                var re = /property\s+(?:color|string|var)\s+(\w+)\s*:\s*["']?#?([0-9a-fA-F]{6,8})\b/g
                var r
                while ((r = re.exec(s)) !== null) m[norm(r[1])] = "#" + r[2]
            }
        } catch (e) { console.log("omnitrix theme: parse error " + e) }
        return m
    }

    readonly property color primary: g("primary", "#b8c4ff")
    readonly property color surface: g("surface", g("background", "#121316"))
    readonly property color fg: g("on_surface", g("on_background", g("foreground", "#e3e2e6")))
    readonly property color fgOnPrimary: g("on_primary", "#1e2d61")
    readonly property color surfaceContainer: has("surface_container") ? g("surface_container", "") : mix(surface, primary, 0.05)
    readonly property color surfaceContainerHigh: has("surface_container_high") ? g("surface_container_high", "") : mix(surface, primary, 0.10)
    readonly property color fgDim: has("on_surface_variant") ? g("on_surface_variant", "") : mix(fg, surface, 0.35)
    readonly property color tertiary: has("tertiary") ? g("tertiary", "") : Qt.hsla((Math.max(0, primary.hslHue) + 0.18) % 1, primary.hslSaturation, primary.hslLightness, 1)
    readonly property color secondary: has("secondary") ? g("secondary", "") : Qt.hsla((Math.max(0, primary.hslHue) + 0.06) % 1, primary.hslSaturation * 0.6, primary.hslLightness, 1)
    readonly property color primaryContainer: has("primary_container") ? g("primary_container", "") : mix(surface, primary, 0.35)
    readonly property color secondaryContainer: has("secondary_container") ? g("secondary_container", "") : mix(surface, secondary, 0.30)
    readonly property color tertiaryContainer: has("tertiary_container") ? g("tertiary_container", "") : mix(surface, tertiary, 0.30)
    readonly property color outlineVariant: Qt.rgba(primary.r, primary.g, primary.b, 0.30)
    readonly property color glass: Qt.rgba(surface.r, surface.g, surface.b, 0.42)
    readonly property color shadow: g("shadow", "#000000")

    readonly property real hue: Math.max(0, primary.hslHue)
    readonly property real sat: Math.min(0.85, primary.hslSaturation * 1.15)
    readonly property color accent: primaryContainer
    readonly property color accentDeep: Qt.rgba(primaryContainer.r, primaryContainer.g, primaryContainer.b, 0.55)
    readonly property color well: Qt.rgba(0, 0, 0, 0.26)
    readonly property color plate: Qt.rgba(1, 1, 1, 0.04)

    onMapChanged: console.log("omnitrix theme: " + Object.keys(map).length + " keys | primary=" + primary + " surface=" + surface + " tertiary=" + tertiary)

    FileView {
        path: root.home + "/.config/quickshell/omnitrix/colors.json"
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: root.mapA = root.parseText(text())
    }
    FileView {
        path: root.home + "/.local/state/quickshell/user/generated/colors.json"
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: root.mapB = root.parseText(text())
    }
}
