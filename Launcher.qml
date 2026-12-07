import QtQuick
import QtQuick.Shapes
import Quickshell
import Quickshell.Wayland

PanelWindow {
    id: win

    property bool shown: false
    property real open: shown ? 1 : 0
    Behavior on open { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }

    // opening choreography: one progress value, each part picks its own window
    property real intro: 0
    property bool introAnim: true
    Behavior on intro { enabled: win.introAnim; NumberAnimation { duration: win.shown ? 1100 : 170; easing.type: Easing.Linear } }
    Timer { id: introStart; interval: 80; onTriggered: win.intro = 1 }
    Connections {
        target: win
        function onShownChanged() {
            if (win.shown) { win.introAnim = false; win.intro = 0; win.introAnim = true; introStart.restart() }
            else { introStart.stop(); win.intro = 0 }
        }
    }
    function seg(a, b) {
        var t = Math.max(0, Math.min(1, (intro - a) / (b - a)))
        return 1 - Math.pow(1 - t, 3)
    }
    readonly property real spin: -1080 * (1 - seg(0.0, 0.9))
    readonly property real fspin: 720 * (1 - seg(0.1, 0.9))

    visible: open > 0.01 || intro > 0.01
    color: "transparent"
    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.namespace: "omnitrix"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: shown ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    function mod(a, n) { return ((a % n) + n) % n }

    // ---------- outer ring ----------
    readonly property var apps: Apps.filtered
    readonly property int count: apps.length
    readonly property bool scrolling: count > 16
    readonly property int slots: scrolling ? 16 : count
    readonly property real ostep: 360 / Math.max(1, slots)
    property int target: 0
    property bool animate: true
    property real pos: target
    Behavior on pos { enabled: win.animate; NumberAnimation { duration: 300; easing.type: Easing.OutCubic } }
    readonly property int cur: count > 0 ? mod(target, count) : 0
    readonly property var curApp: count > 0 ? apps[cur] : null

    // ---------- favorites ring (turns the opposite way) ----------
    readonly property var favs: Apps.favorites
    readonly property int fcount: favs.length
    readonly property int fwin: Math.min(fcount, 7)
    readonly property real flo: -Math.floor((fwin - 1) / 2) - 0.5
    readonly property real fstep: 38
    property int ftarget: 0
    property bool fanimate: true
    property real fpos: ftarget
    Behavior on fpos { enabled: win.fanimate; NumberAnimation { duration: 300; easing.type: Easing.OutCubic } }
    readonly property int fcur: fcount > 0 ? mod(ftarget, fcount) : 0
    readonly property var favApp: fcount > 0 ? favs[fcur] : null

    property bool inner: false
    readonly property var focusApp: inner ? favApp : curApp

    property bool shiftHeld: false
    property bool shiftUsed: false
    property real wheelAcc: 0

    function resetOuter() { animate = false; target = 0; animate = true }
    function resetInner() { fanimate = false; ftarget = 0; fanimate = true }
    function step(d) {
        if (inner) { if (fcount > 0) ftarget += d }
        else if (count > 0) target += d
    }
    function launch() {
        var a = focusApp
        if (a) { a.execute(); shown = false }
    }
    function iconFor(e) {
        if (!e || !e.icon) return ""
        if (e.icon.charAt(0) === "/") return "file://" + e.icon
        return Quickshell.iconPath(e.icon, true)
    }
    function onWheelEvent(w) {
        var usePx = w.pixelDelta.y !== 0 || w.pixelDelta.x !== 0
        var d = usePx ? (w.pixelDelta.y !== 0 ? w.pixelDelta.y : w.pixelDelta.x)
                      : (w.angleDelta.y !== 0 ? w.angleDelta.y : w.angleDelta.x)
        var th = usePx ? 50 : 120
        if (wheelAcc * d < 0) wheelAcc = 0
        wheelAcc += d
        while (wheelAcc >= th) { step(-1); wheelAcc -= th }
        while (wheelAcc <= -th) { step(1); wheelAcc += th }
        w.accepted = true
    }
    function handleKey(e) {
        if (e.key === Qt.Key_Shift) {
            if (!e.isAutoRepeat) { shiftHeld = true; shiftUsed = false }
            e.accepted = true
            return
        }
        if (shiftHeld) shiftUsed = true
        if ((e.modifiers & Qt.ControlModifier) && e.key === Qt.Key_F) {
            Apps.toggleFav(focusApp)
            e.accepted = true
            return
        }
        switch (e.key) {
        case Qt.Key_Right: case Qt.Key_Down: case Qt.Key_Tab: step(1); break
        case Qt.Key_Left: case Qt.Key_Up: case Qt.Key_Backtab: step(-1); break
        case Qt.Key_PageDown: step(5); break
        case Qt.Key_PageUp: step(-5); break
        case Qt.Key_Return: case Qt.Key_Enter: launch(); break
        case Qt.Key_Escape: shown = false; break
        default:
            if (e.text.length > 0 && !(e.modifiers & Qt.ControlModifier)) inner = false
            return
        }
        e.accepted = true
    }
    function handleRelease(e) {
        if (e.key === Qt.Key_Shift) {
            if (shiftHeld && !shiftUsed) inner = !inner
            shiftHeld = false
            e.accepted = true
        }
    }

    onAppsChanged: resetOuter()
    onFcountChanged: { fanimate = false; ftarget = fcount > 0 ? mod(ftarget, fcount) : 0; fanimate = true }
    onShownChanged: {
        if (shown) {
            input.text = ""
            inner = false
            resetOuter()
            resetInner()
            Qt.callLater(function() { input.forceActiveFocus() })
        }
    }

    Item {
        id: root
        anchors.fill: parent
        focus: true
        Keys.onPressed: event => win.handleKey(event)
        Keys.onReleased: event => win.handleRelease(event)

        Rectangle {
            anchors.fill: parent
            color: Qt.rgba(0, 0, 0, 0.38 * win.open)
            MouseArea {
                anchors.fill: parent
                onClicked: win.shown = false
                onWheel: w => win.onWheelEvent(w)
            }
        }

        Text {
            visible: root.height - stage.s > 90
            anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 18 }
            opacity: win.open * 0.7
            text: "Shift  favorites      Ctrl+F  pin / unpin      Enter  launch      Esc  close"
            color: Theme.fgDim
            font.family: Theme.font; font.pixelSize: 13
        }

        Item {
            id: stage
            readonly property real s: Math.min(win.width * 0.9, win.height * 0.8, 600)
            readonly property real iconSize: s * 0.074
            readonly property real ringR: s * 0.415
            readonly property real favR: s * 0.275
            readonly property real favSize: s * 0.082
            width: s; height: s
            anchors.centerIn: parent
            opacity: win.open
            scale: 0.9 + 0.1 * win.seg(0.0, 0.6)

            MouseArea { anchors.fill: parent; onWheel: w => win.onWheelEvent(w) }

            // rim, band, well
            Rectangle {
                anchors.centerIn: parent
                width: stage.s * 0.98; height: width; radius: width / 2
                color: Theme.glass
                border.width: 1; border.color: Theme.outlineVariant
            }
            Rectangle {
                anchors.centerIn: parent
                width: stage.s * 0.93; height: width; radius: width / 2
                color: Theme.plate
                border.width: 1; border.color: Qt.alpha(Theme.outlineVariant, 0.6)
            }
            Rectangle {
                anchors.centerIn: parent
                width: stage.s * 0.72; height: width; radius: width / 2
                color: Theme.well
                border.width: 1; border.color: Qt.alpha(Theme.outlineVariant, 0.8)
            }

            // selected segment: solid deep accent wedge
            Shape {
                id: wedge
                anchors.fill: parent
                visible: win.count > 0
                opacity: (win.inner ? 0.35 : 1) * win.seg(0.5, 0.9)
                Behavior on opacity { NumberAnimation { duration: 160 } }
                preferredRendererType: Shape.CurveRenderer
                readonly property real half: Math.min(win.ostep, 45) / 2
                readonly property real ro: stage.s * 0.462
                readonly property real ri: stage.s * 0.362
                readonly property real a0: (-90 - half) * Math.PI / 180
                readonly property real a1: (-90 + half) * Math.PI / 180
                ShapePath {
                    strokeColor: "transparent"
                    fillColor: Theme.accentDeep
                    startX: stage.s / 2 + wedge.ro * Math.cos(wedge.a0)
                    startY: stage.s / 2 + wedge.ro * Math.sin(wedge.a0)
                    PathAngleArc {
                        moveToStart: false
                        centerX: stage.s / 2; centerY: stage.s / 2
                        radiusX: wedge.ro; radiusY: wedge.ro
                        startAngle: -90 - wedge.half; sweepAngle: wedge.half * 2
                    }
                    PathLine { x: stage.s / 2 + wedge.ri * Math.cos(wedge.a1); y: stage.s / 2 + wedge.ri * Math.sin(wedge.a1) }
                    PathAngleArc {
                        moveToStart: false
                        centerX: stage.s / 2; centerY: stage.s / 2
                        radiusX: wedge.ri; radiusY: wedge.ri
                        startAngle: -90 + wedge.half; sweepAngle: -wedge.half * 2
                    }
                    PathLine { x: stage.s / 2 + wedge.ro * Math.cos(wedge.a0); y: stage.s / 2 + wedge.ro * Math.sin(wedge.a0) }
                }
            }

            // segment gaps (turn with the ring, like a rotary selector)
            Item {
                width: stage.s; height: stage.s
                rotation: -win.pos * win.ostep + win.spin
                Repeater {
                    model: win.slots
                    delegate: Item {
                        required property int index
                        x: stage.s / 2; y: stage.s / 2
                        width: 0; height: 0
                        rotation: -90 + (index + 0.5) * win.ostep
                        Rectangle {
                            x: stage.s * 0.358; y: -2.5
                            width: stage.s * 0.112; height: 5
                            color: Theme.well
                        }
                    }
                }
            }

            // rim details: accent pointer + three neutral index notches
            Shape {
                anchors.fill: parent
                preferredRendererType: Shape.CurveRenderer
                ShapePath {
                    strokeColor: "transparent"; fillColor: Theme.accent
                    startX: stage.s / 2 - stage.s * 0.016; startY: stage.s * 0.004
                    PathLine { x: stage.s / 2 + stage.s * 0.016; y: stage.s * 0.004 }
                    PathLine { x: stage.s / 2; y: stage.s * 0.034 }
                    PathLine { x: stage.s / 2 - stage.s * 0.016; y: stage.s * 0.004 }
                }
            }
            Repeater {
                model: []
                delegate: Item {
                    required property int modelData
                    x: stage.s / 2; y: stage.s / 2; width: 0; height: 0
                    rotation: modelData
                    Rectangle {
                        x: stage.s * 0.455; y: -1.5
                        width: stage.s * 0.02; height: 3; radius: 1.5
                        color: Qt.alpha(Theme.fgDim, 0.5)
                    }
                }
            }

            // favorites orbit track
            Rectangle {
                anchors.centerIn: parent
                visible: false; width: stage.favR * 2; height: width; radius: width / 2
                color: "transparent"
                border.width: 1
                border.color: Qt.alpha(Theme.outlineVariant, win.inner ? 0.9 : 0.5)
            }

            // ---------- outer app ring ----------
            Item {
                anchors.fill: parent
                opacity: win.inner ? 0.5 : 1
                Behavior on opacity { NumberAnimation { duration: 160 } }

                Repeater {
                    model: win.apps
                    delegate: Item {
                        id: d
                        required property var modelData
                        required property int index

                        readonly property real rel: {
                            var n = win.count
                            if (n === 0) return 0
                            var x = index - win.pos
                            return win.scrolling ? ((((x + 1) % n) + n) % n) - 1 : (((x % n) + n) % n)
                        }
                        readonly property real dist: win.scrolling ? Math.abs(rel) : Math.min(rel, win.count - rel)
                        readonly property real emph: Math.max(0, 1 - dist)
                        readonly property real sel: win.inner ? 0 : emph
                        readonly property real fade: !win.scrolling ? 1
                            : (rel < 0 ? 1 + rel : (rel > win.slots - 2 ? Math.max(0, win.slots - 1 - rel) : 1))
                        readonly property real ang: (-90 + rel * win.ostep + win.spin) * Math.PI / 180
                        readonly property real rpos: Math.max(0, Math.min(1, rel / Math.max(1, win.slots)))
                        readonly property real intr: win.seg(0.12 + rpos * 0.35, 0.42 + rpos * 0.35)

                        visible: fade * intr > 0.01
                        opacity: fade * intr
                        width: stage.iconSize; height: width
                        x: stage.s / 2 + stage.ringR * Math.cos(ang) - width / 2
                        y: stage.s / 2 + stage.ringR * Math.sin(ang) - height / 2
                        scale: (1 + 0.32 * emph + (ma.containsMouse && emph < 0.5 ? 0.1 : 0)) * (0.55 + 0.45 * intr)
                        z: emph * 10

                        Rectangle {
                            anchors.fill: parent; radius: width / 2
                            color: Theme.mix(Theme.well, Theme.surfaceContainerHigh, 0.3 + 0.7 * d.emph)
                            border.width: 1 + 1.6 * d.sel
                            border.color: Theme.mix(Theme.outlineVariant, Theme.accent, d.sel)
                        }
                        Image {
                            id: img
                            anchors.centerIn: parent
                            width: parent.width * 0.64; height: width
                            sourceSize: Qt.size(96, 96)
                            asynchronous: true
                            fillMode: Image.PreserveAspectFit
                            source: d.visible ? win.iconFor(d.modelData) : ""
                        }
                        Rectangle {
                            anchors.centerIn: parent
                            visible: img.status !== Image.Ready
                            width: parent.width * 0.64; height: width; radius: width / 2
                            color: Theme.accentDeep
                            Text {
                                anchors.centerIn: parent
                                text: (d.modelData.name || "?").charAt(0).toUpperCase()
                                color: Theme.fg
                                font.family: Theme.font; font.pixelSize: parent.width * 0.52
                                font.weight: Font.DemiBold
                            }
                        }
                        Rectangle {
                            visible: Apps.isFav(d.modelData)
                            width: parent.width * 0.22; height: width; radius: width / 2
                            x: parent.width * 0.76; y: parent.height * 0.0
                            color: Theme.accent
                            border.width: 1.5; border.color: Theme.plate
                        }
                        MouseArea {
                            id: ma
                            anchors.fill: parent
                            hoverEnabled: true
                            onWheel: w => win.onWheelEvent(w)
                            onClicked: {
                                if (win.inner) { win.inner = false; return }
                                if (d.dist < 0.5) win.launch()
                                else win.target += Math.round(win.scrolling ? d.rel : (d.rel > win.count / 2 ? d.rel - win.count : d.rel))
                            }
                        }
                    }
                }
            }

            // ---------- favorites ring ----------
            Item {
                anchors.fill: parent
                opacity: (win.inner ? 1 : 0.55) * win.seg(0.35, 0.85)
                Behavior on opacity { NumberAnimation { duration: 160 } }

                Repeater {
                    model: win.favs
                    delegate: Item {
                        id: f
                        required property var modelData
                        required property int index

                        readonly property real rel: {
                            var n = win.fcount
                            if (n === 0) return 0
                            var x = index - win.fpos - win.flo
                            return (((x % n) + n) % n) + win.flo
                        }
                        readonly property real fade: Math.max(0, Math.min(1, 2 * Math.min(rel - win.flo, win.flo + win.fwin - rel)))
                        readonly property real emph: Math.max(0, 1 - Math.abs(rel))
                        readonly property real sel: win.inner ? emph : 0
                        readonly property real ang: (-90 - rel * win.fstep + win.fspin) * Math.PI / 180

                        visible: fade > 0.01
                        opacity: fade
                        width: stage.favSize; height: width
                        x: stage.s / 2 + stage.favR * Math.cos(ang) - width / 2
                        y: stage.s / 2 + stage.favR * Math.sin(ang) - height / 2
                        scale: (1 + 0.22 * emph) * (0.6 + 0.4 * win.seg(0.35, 0.85))
                        z: emph * 10

                        Rectangle {
                            anchors.fill: parent; radius: width / 2
                            color: Theme.mix(Theme.mix(Theme.well, Theme.surfaceContainerHigh, 0.45), Theme.accentDeep, f.sel * 0.85)
                            border.width: 1 + 1.6 * f.sel
                            border.color: Theme.mix(Theme.outlineVariant, Theme.accent, f.sel)
                        }
                        Image {
                            id: fimg
                            anchors.centerIn: parent
                            width: parent.width * 0.62; height: width
                            sourceSize: Qt.size(96, 96)
                            asynchronous: true
                            fillMode: Image.PreserveAspectFit
                            source: f.visible ? win.iconFor(f.modelData) : ""
                        }
                        Text {
                            anchors.centerIn: parent
                            visible: fimg.status !== Image.Ready
                            text: (f.modelData.name || "?").charAt(0).toUpperCase()
                            color: Theme.fg
                            font.family: Theme.font; font.pixelSize: parent.width * 0.45
                        }
                        MouseArea {
                            anchors.fill: parent
                            onWheel: w => win.onWheelEvent(w)
                            onClicked: {
                                if (win.inner && f.emph > 0.5) win.launch()
                                else { win.inner = true; win.ftarget += Math.round(f.rel) }
                            }
                        }
                    }
                }
            }

            // ---------- Omnitrix face ----------
            Item {
                id: face
                MouseArea { anchors.centerIn: parent; width: parent.width * 0.76; height: width; cursorShape: Qt.PointingHandCursor; onWheel: w => win.onWheelEvent(w); onClicked: win.launch() }
                anchors.centerIn: parent
                opacity: win.seg(0.08, 0.5)
                scale: 0.72 + 0.28 * win.seg(0.08, 0.62)
                width: stage.s * 0.38; height: width

                // top plate (machined bar)
                Rectangle {
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: -parent.width * 0.04
                    width: parent.width * 0.28; height: parent.width * 0.075; radius: 3
                    gradient: Gradient {
                        GradientStop { position: 0.0; color: Qt.alpha(Theme.primary, 0.85) }
                        GradientStop { position: 1.0; color: Qt.alpha(Theme.accent, 0.7) }
                    }
                }
                // metal bezel
                Rectangle {
                    anchors.fill: parent; radius: width / 2
                    gradient: Gradient {
                        GradientStop { position: 0.0; color: Theme.mix(Theme.surfaceContainerHigh, Theme.fg, 0.14) }
                        GradientStop { position: 1.0; color: Theme.mix(Theme.surface, Theme.surfaceContainer, 0.5) }
                    }
                    border.width: 1; border.color: Theme.outlineVariant
                }
                // inlay track + two solid side inlays
                Rectangle {
                    anchors.centerIn: parent
                    width: parent.width * 0.86; height: width; radius: width / 2
                    color: "transparent"
                    border.width: stage.s * 0.010; border.color: Theme.accentDeep
                }
                Shape {
                    anchors.fill: parent
                    preferredRendererType: Shape.CurveRenderer
                    ShapePath {
                        strokeColor: Theme.accent; strokeWidth: stage.s * 0.022; fillColor: "transparent"; capStyle: ShapePath.FlatCap
                        PathAngleArc { centerX: face.width / 2; centerY: face.height / 2; radiusX: face.width * 0.43; radiusY: face.width * 0.43; startAngle: 148; sweepAngle: 64 }
                    }
                    ShapePath {
                        strokeColor: Theme.accent; strokeWidth: stage.s * 0.022; fillColor: "transparent"; capStyle: ShapePath.FlatCap
                        PathAngleArc { centerX: face.width / 2; centerY: face.height / 2; radiusX: face.width * 0.43; radiusY: face.width * 0.43; startAngle: -32; sweepAngle: 64 }
                    }
                }
                // dial
                Rectangle {
                    anchors.centerIn: parent
                    width: parent.width * 0.76; height: width; radius: width / 2
                    color: Theme.mix(Theme.well, Qt.rgba(0, 0, 0, 1), 0.3)
                    border.width: 1; border.color: Qt.alpha(Theme.outlineVariant, 0.9)
                }
                // position counter
                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: parent.height * 0.135
                    visible: win.inner ? win.fcount > 0 : win.count > 0
                    text: win.inner ? (win.fcur + 1) + " / " + win.fcount : (win.cur + 1) + " / " + win.count
                    color: Theme.fgDim
                    font.family: Theme.font; font.pixelSize: stage.s * 0.0155
                }

                Column {
                    id: info
                    anchors.centerIn: parent
                    spacing: stage.s * 0.008
                    visible: win.focusApp !== null && win.focusApp !== undefined
                    Image {
                        anchors.horizontalCenter: parent.horizontalCenter
                        width: face.width * 0.27; height: width
                        sourceSize: Qt.size(128, 128)
                        asynchronous: true
                        fillMode: Image.PreserveAspectFit
                        source: win.iconFor(win.focusApp)
                    }
                    Text {
                        width: face.width * 0.62
                        horizontalAlignment: Text.AlignHCenter
                        elide: Text.ElideRight
                        text: win.focusApp ? win.focusApp.name : ""
                        color: Theme.fg
                        font.family: Theme.font; font.pixelSize: stage.s * 0.033
                        font.weight: Font.Medium
                    }
                    Text {
                        width: face.width * 0.58
                        horizontalAlignment: Text.AlignHCenter
                        elide: Text.ElideRight
                        text: win.focusApp ? ((Apps.isFav(win.focusApp) ? "★  " : "") + (win.focusApp.comment || win.focusApp.genericName || "")) : ""
                        color: Theme.fgDim
                        font.family: Theme.font; font.pixelSize: stage.s * 0.0165
                    }
                }
                SequentialAnimation {
                    id: pop
                    NumberAnimation { target: info; property: "scale"; from: 0.9; to: 1; duration: 150; easing.type: Easing.OutCubic }
                }
                Connections {
                    target: win
                    function onFocusAppChanged() { pop.restart() }
                }
                Text {
                    anchors.centerIn: parent
                    visible: !info.visible
                    width: face.width * 0.6
                    horizontalAlignment: Text.AlignHCenter
                    wrapMode: Text.Wrap
                    text: win.inner ? "No favorites yet\nCtrl+F pins an app" : "No apps match\n“" + Apps.query + "”"
                    color: Theme.fgDim
                    font.family: Theme.font; font.pixelSize: stage.s * 0.025
                }
            }

            // ---------- search ----------
            Rectangle {
                id: pill
                width: stage.s * 0.38; height: stage.s * 0.062; radius: height / 2
                x: (stage.s - width) / 2
                y: stage.s * 0.5 + face.height / 2 + stage.s * 0.035 + (1 - win.seg(0.45, 0.9)) * stage.s * 0.035
                opacity: win.seg(0.45, 0.9)
                color: Theme.well
                border.width: input.activeFocus ? 1.5 : 1
                border.color: input.activeFocus ? Theme.accent : Theme.outlineVariant

                Item {
                    id: mag
                    x: pill.height * 0.42
                    anchors.verticalCenter: parent.verticalCenter
                    width: 16; height: 16
                    Rectangle { width: 11; height: 11; radius: 6; color: "transparent"; border.width: 2; border.color: Theme.fgDim }
                    Rectangle { x: 9; y: 10; width: 7; height: 2; radius: 1; rotation: 45; transformOrigin: Item.Left; color: Theme.fgDim }
                }
                TextInput {
                    id: input
                    anchors {
                        left: mag.right; leftMargin: 10
                        right: clearBtn.left; rightMargin: 6
                        verticalCenter: parent.verticalCenter
                    }
                    color: Theme.fg
                    selectionColor: Theme.accent
                    selectedTextColor: Theme.fg
                    font.family: Theme.font; font.pixelSize: stage.s * 0.025
                    clip: true
                    focus: true
                    onTextChanged: Apps.query = text
                    Keys.onPressed: event => win.handleKey(event)
                    Keys.onReleased: event => win.handleRelease(event)
                    Text {
                        visible: !input.text
                        text: "Search apps…"
                        color: Theme.fgDim
                        font: input.font
                        width: parent.width; elide: Text.ElideRight
                        anchors.verticalCenter: parent.verticalCenter
                    }
                }
                Text {
                    id: clearBtn
                    anchors { right: parent.right; rightMargin: pill.height * 0.4; verticalCenter: parent.verticalCenter }
                    width: stage.s * 0.04; horizontalAlignment: Text.AlignHCenter
                    visible: input.text !== ""
                    text: "×"
                    color: Theme.fgDim
                    font.family: Theme.font; font.pixelSize: stage.s * 0.04
                    MouseArea {
                        anchors.fill: parent; anchors.margins: -6
                        onClicked: { input.text = ""; input.forceActiveFocus() }
                    }
                }
            }

            // ALL | FAVORITES switch
            Row {
                anchors.horizontalCenter: parent.horizontalCenter
                y: pill.y + pill.height + stage.s * 0.016
                spacing: stage.s * 0.035
                opacity: win.seg(0.55, 0.95)
                Item {
                    width: lblAll.implicitWidth; height: lblAll.implicitHeight + 5
                    Text {
                        id: lblAll
                        text: "ALL"
                        color: win.inner ? Theme.fgDim : Theme.fg
                        opacity: win.inner ? 0.6 : 1
                        font.family: Theme.font; font.pixelSize: stage.s * 0.0155; font.letterSpacing: 1; font.weight: Font.Medium
                    }
                    Rectangle {
                        anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
                        height: 2; radius: 1
                        color: win.inner ? "transparent" : Theme.accent
                    }
                    MouseArea { anchors.fill: parent; onClicked: win.inner = false }
                }
                Item {
                    width: lblFav.implicitWidth; height: lblFav.implicitHeight + 5
                    Text {
                        id: lblFav
                        text: "FAVORITES"
                        color: win.inner ? Theme.fg : Theme.fgDim
                        opacity: win.inner ? 1 : 0.6
                        font.family: Theme.font; font.pixelSize: stage.s * 0.0155; font.letterSpacing: 1; font.weight: Font.Medium
                    }
                    Rectangle {
                        anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
                        height: 2; radius: 1
                        color: win.inner ? Theme.accent : "transparent"
                    }
                    MouseArea { anchors.fill: parent; onClicked: win.inner = true }
                }
            }
        }
    }
}
