pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.plasmoid

PlasmoidItem {
    id: root

    readonly property bool editMode: Plasmoid.containment?.corona?.editMode ?? false
    Plasmoid.status: editMode ? PlasmaCore.Types.PassiveStatus : PlasmaCore.Types.HiddenStatus
    Plasmoid.backgroundHints: PlasmaCore.Types.NoBackground

    preferredRepresentation: compactRepresentation

    compactRepresentation: Item {
        Layout.preferredWidth: root.editMode ? 24 : 0
        Layout.preferredHeight: root.editMode ? 24 : 0
        Layout.maximumWidth: root.editMode ? 24 : 0
        Layout.maximumHeight: root.editMode ? 24 : 0
        visible: root.editMode

        Rectangle {
            anchors.centerIn: parent
            width: 18
            height: 18
            radius: 9
            color: "#38bdf8"
            opacity: 0.75
            border.width: 1
            border.color: "#ffffff"
        }
    }

    property Item panelLayout: {
        let p = root.parent;
        for (let i = 0; i < 8 && p; i++) {
            if (p.toString().indexOf("GridLayout") !== -1) {
                return p;
            }
            p = p.parent;
        }
        return null;
    }

    property int panelChildCount: panelLayout ? panelLayout.children.length : 0
    onPanelLayoutChanged: rescanTimer.restart()
    onPanelChildCountChanged: rescanTimer.restart()

    property var trackedStates: []
    property Item watchedList: null
    property HoverHandler listHoverHandler: null
    property DockGlidingPill glidingPill: null
    property int lastLoggedCount: -1

    component DockGlidingPill: Item {
        id: gp
        property Item targetTask: null
        property Item hostList: null
        property bool animateSlide: false
        readonly property bool pillShown: targetTask !== null && targetTask.visible

        z: -1
        width: 92
        height: 66
        x: (hostList ? hostList.x : 0) + (targetTask ? (targetTask.x + (targetTask.width - width) * 0.5) : 0)
        y: (hostList ? hostList.y : 0) + (hostList ? ((hostList.height - height) * 0.5) : 2)
        opacity: pillShown ? 1.0 : 0.0
        visible: opacity > 0.005

        // Soft feathered elliptical light bloom painted once (zero box or edge behind lifted icon)
        Canvas {
            anchors.fill: parent
            renderStrategy: Canvas.Cooperative
            onVisibleChanged: if (visible) requestPaint()
            onWidthChanged: if (visible) requestPaint()
            Component.onCompleted: requestPaint()
            onPaint: {
                const ctx = getContext("2d");
                const w = width;
                const h = height;
                if (w <= 0 || h <= 0) {
                    return;
                }
                ctx.clearRect(0, 0, w, h);
                ctx.save();
                ctx.translate(w * 0.5, h * 0.5);
                ctx.scale(1.30, 0.94);
                const rad = ctx.createRadialGradient(0, 0, 2, 0, 0, 32);
                rad.addColorStop(0.0, "rgba(224, 242, 254, 0.16)");
                rad.addColorStop(0.42, "rgba(147, 197, 253, 0.065)");
                rad.addColorStop(0.75, "rgba(96, 165, 250, 0.018)");
                rad.addColorStop(1.0, "rgba(56, 189, 248, 0.0)");
                ctx.fillStyle = rad;
                ctx.beginPath();
                ctx.arc(0, 0, 32, 0, Math.PI * 2);
                ctx.fill();
                ctx.restore();
            }
        }

        Behavior on x {
            enabled: gp.animateSlide
            NumberAnimation { duration: 95; easing.type: Easing.OutQuad }
        }
        Behavior on opacity {
            NumberAnimation { duration: 105; easing.type: Easing.OutCubic }
        }

        onPillShownChanged: {
            if (pillShown) {
                enableSlideTimer.restart();
            } else {
                enableSlideTimer.stop();
                animateSlide = false;
            }
        }

        Timer {
            id: enableSlideTimer
            interval: 16
            repeat: false
            onTriggered: {
                if (gp.pillShown) {
                    gp.animateSlide = true;
                }
            }
        }
    }

    component DockHalo: Item {
        id: hl
        property bool isActiveWin: false
        anchors.fill: parent
        z: -2

        // Soft feathered bottom-anchored spotlight behind active window (zero shape edges)
        Canvas {
            anchors.centerIn: parent
            anchors.verticalCenterOffset: 2
            width: 68
            height: 60
            opacity: hl.isActiveWin ? 1.0 : 0.0
            visible: opacity > 0.005
            renderStrategy: Canvas.Cooperative
            onVisibleChanged: if (visible) requestPaint()
            onWidthChanged: if (visible) requestPaint()
            Component.onCompleted: requestPaint()
            onPaint: {
                const ctx = getContext("2d");
                const w = width;
                const h = height;
                if (w <= 0 || h <= 0) {
                    return;
                }
                ctx.clearRect(0, 0, w, h);
                const rad = ctx.createRadialGradient(w * 0.5, h * 0.55, 2, w * 0.5, h * 0.55, 28);
                rad.addColorStop(0.0, "rgba(96, 165, 250, 0.13)");
                rad.addColorStop(0.55, "rgba(56, 189, 248, 0.04)");
                rad.addColorStop(1.0, "rgba(56, 189, 248, 0.0)");
                ctx.fillStyle = rad;
                ctx.fillRect(0, 0, w, h);
            }

            Behavior on opacity {
                NumberAnimation { duration: 160 }
            }
        }
    }

    component DockIndicator: Item {
        id: ov
        property bool isRunning: false
        property bool isActiveWin: false
        property bool isMinimized: false
        property bool isHovered: false
        readonly property bool pointerHovered: ovHover.hovered
        readonly property point pointerPos: ovHover.point.position

        anchors.fill: parent
        z: 50

        // Placed inside z:50 overlay above Task MouseArea so HoverMove always arrives cleanly without blocking clicks.
        HoverHandler {
            id: ovHover
            acceptedDevices: PointerDevice.Mouse | PointerDevice.Stylus
            blocking: false
            onHoveredChanged: root.updateHoverState()
            onPointChanged: root.updateHoverState()
        }

        // Outer soft glow behind running-app pill indicator
        Rectangle {
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottom: parent.bottom
            anchors.bottomMargin: 2
            width: pillDot.width + 7
            height: pillDot.height + 4
            radius: height * 0.5
            color: ov.isActiveWin ? "#38bdf8" : "#93c5fd"
            opacity: !ov.isRunning ? 0.0 : (ov.isMinimized ? 0.14 : (ov.isActiveWin ? 0.58 : 0.34))
            visible: ov.isRunning

            Behavior on width {
                NumberAnimation { duration: 170; easing.type: Easing.OutCubic }
            }
            Behavior on opacity {
                NumberAnimation { duration: 170 }
            }
        }

        // Crisp macOS-style glowing indicator pill raised 3px above bottom edge
        Rectangle {
            id: pillDot
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottom: parent.bottom
            anchors.bottomMargin: 3
            width: !ov.isRunning ? 0 : (ov.isActiveWin ? 18 : (ov.isMinimized ? 5 : 8))
            height: ov.isActiveWin ? 3.8 : 3.2
            radius: height * 0.5
            color: ov.isActiveWin ? "#ffffff" : (ov.isMinimized ? "#cbd5e1" : "#e0f2fe")
            opacity: !ov.isRunning ? 0.0 : (ov.isMinimized ? 0.58 : 0.98)
            visible: ov.isRunning

            Behavior on width {
                NumberAnimation { duration: 175; easing.type: Easing.OutBack }
            }
            Behavior on opacity {
                NumberAnimation { duration: 160 }
            }
        }
    }

    component DockState: QtObject {
        id: st
        property Item task: null
        property Item iconBox: null
        property var frameObj: null
        property DockIndicator indicator: null
        property DockHalo halo: null
        property real targetLift: -1.0
        property real targetXScale: 0.96
        property real targetYScale: 0.96
        property bool isRunning: false
        property bool isActiveWin: false
        property bool isMinimized: false

        property Scale scaleTx: Scale {
            origin.x: (st.iconBox?.width ?? 54) * 0.5
            origin.y: (st.iconBox?.height ?? 54) * 0.90
            xScale: st.targetXScale
            yScale: st.targetYScale
            Behavior on xScale {
                NumberAnimation {
                    duration: 150
                    easing.type: st.targetXScale > 1.00 ? Easing.OutBack : Easing.OutCubic
                    easing.overshoot: 0.75
                }
            }
            Behavior on yScale {
                NumberAnimation {
                    duration: 160
                    easing.type: st.targetYScale > 1.00 ? Easing.OutBack : Easing.OutCubic
                    easing.overshoot: 0.90
                }
            }
        }

        property Translate transTx: Translate {
            x: 0
            y: st.targetLift
            Behavior on y {
                NumberAnimation {
                    duration: 150
                    easing.type: st.targetLift < -1.5 ? Easing.OutBack : Easing.OutCubic
                    easing.overshoot: 0.75
                }
            }
        }

        Component.onCompleted: {
            if (iconBox) {
                iconBox.clip = false;
                iconBox.transform = [scaleTx, transTx];
            }
            if (task) {
                task.clip = false;
            }
            if (frameObj) {
                frameObj.clip = false;
            }
        }
    }

    Timer {
        id: rescanTimer
        interval: 150
        repeat: false
        onTriggered: root.scanTaskManager()
    }

    Timer {
        id: watchTimer
        interval: 650
        repeat: true
        running: true
        onTriggered: {
            if (root.trackedStates.length === 0) {
                root.scanTaskManager();
            } else {
                root.refreshRunningFlags();
                root.updateHoverState();
            }
        }
    }

    Component {
        id: listHoverComponent
        HoverHandler {
            acceptedDevices: PointerDevice.Mouse | PointerDevice.Stylus
            blocking: false
            onHoveredChanged: root.updateHoverState()
            onPointChanged: root.updateHoverState()
        }
    }

    Component {
        id: glidingPillComponent
        DockGlidingPill {}
    }

    Component {
        id: haloComponent
        DockHalo {}
    }

    Component {
        id: indicatorOverlayComponent
        DockIndicator {}
    }

    Component {
        id: dockStateComponent
        DockState {}
    }

    function unclipAncestors(item, stopAt) {
        let cur = item;
        for (let i = 0; i < 12 && cur; i++) {
            if (cur.clip === true) {
                cur.clip = false;
            }
            if (cur === stopAt) break;
            cur = cur.parent;
        }
    }

    function findTaskManagerRoot() {
        if (!panelLayout) return null;
        for (let i = 0; i < panelLayout.children.length; i++) {
            const c = panelLayout.children[i];
            const pname = c?.applet?.plasmoid?.pluginName ?? c?.plasmoid?.pluginName ?? "";
            if (pname === "org.kde.plasma.icontasks" || pname === "org.kde.plasma.taskmanager") {
                return c;
            }
        }
        return null;
    }

    function findFrameSvgChild(item) {
        if (!item) return null;
        for (let i = 0; i < item.children.length; i++) {
            const c = item.children[i];
            if (c.toString().indexOf("FrameSvg") !== -1) {
                return c;
            }
        }
        return null;
    }

    function hasFrameSvgChild(item) {
        return findFrameSvgChild(item) !== null;
    }

    function findFirstIconBox(item, depth) {
        if (!item || depth > 5) return null;
        for (let i = 0; i < item.children.length; i++) {
            const c = item.children[i];
            const s = c.toString();
            const looksLikeIcon = (s.indexOf("Icon") !== -1 && s.indexOf("FrameSvg") === -1)
                || (c.hasOwnProperty("isMask") && c.hasOwnProperty("source") && c.hasOwnProperty("valid"));
            if (looksLikeIcon && c.width >= 16) {
                const p = c.parent;
                if (p && p !== item && p.width >= 20 && !hasFrameSvgChild(p)) {
                    return p;
                }
                return c;
            }
            const nested = findFirstIconBox(c, depth + 1);
            if (nested) return nested;
        }
        return null;
    }

    function findTaskListNode(item, depth) {
        if (!item || depth > 6) return null;
        const s = item.toString();
        if (s.indexOf("TaskList") !== -1 || (s.indexOf("QQuickGrid") !== -1 && item.children.length > 0)) {
            return item;
        }
        for (let i = 0; i < item.children.length; i++) {
            const found = findTaskListNode(item.children[i], depth + 1);
            if (found) return found;
        }
        return null;
    }

    function isTaskDelegate(item) {
        if (!item || !item.visible) return false;
        const s = item.toString();
        return s.indexOf("Task_QMLTYPE") !== -1 || item.hasOwnProperty("launcherUrl") || item.hasOwnProperty("itemIndex");
    }

    function findStateForTask(taskItem) {
        for (let i = 0; i < trackedStates.length; i++) {
            const st = trackedStates[i] as DockState;
            if (st && st.task === taskItem) {
                return st;
            }
        }
        return null;
    }

    function updateTaskStateFlags(st) {
        if (!st || !st.task) return;
        const t = st.task;
        const fobj = st.frameObj;
        const pfx = String(fobj ? (fobj.prefix ?? "") : "");
        const hasWinProp = t.hasOwnProperty("isLauncher") ? (t["isLauncher"] !== true) : undefined;
        let running = st.isRunning;
        let active = false;
        let minimized = false;

        if (hasWinProp !== undefined) {
            running = hasWinProp;
        } else if (pfx.indexOf("focus") !== -1 || pfx.indexOf("normal") !== -1 || pfx.indexOf("minimized") !== -1 || pfx.indexOf("attention") !== -1 || pfx.indexOf("progress") !== -1) {
            running = true;
        } else if (pfx === "" || pfx.indexOf("launcher") !== -1 || (pfx.indexOf("south-,") !== -1)) {
            running = false;
        }

        if (running) {
            minimized = (t.hasOwnProperty("isMinimized") && t["isMinimized"] === true) || pfx.indexOf("minimized") !== -1;
            active = !minimized && ((t.hasOwnProperty("activeFocus") && t["activeFocus"] === true) || pfx.indexOf("focus") !== -1);
        }

        st.isRunning = running;
        st.isActiveWin = active;
        st.isMinimized = minimized;
        if (st.indicator) {
            st.indicator.isRunning = running;
            st.indicator.isActiveWin = active;
            st.indicator.isMinimized = minimized;
        }
        if (st.halo) {
            st.halo.isActiveWin = active;
        }
    }

    function refreshRunningFlags() {
        for (let i = 0; i < trackedStates.length; i++) {
            updateTaskStateFlags(trackedStates[i] as DockState);
        }
    }

    function bindTasksList(listNode) {
        const nextStates = [];
        for (let i = 0; i < listNode.children.length; i++) {
            const ch = listNode.children[i];
            if (!isTaskDelegate(ch)) continue;

            let st = findStateForTask(ch);
            if (!st) {
                const box = findFirstIconBox(ch, 0);
                if (!box) continue;
                const frameItem = findFrameSvgChild(ch);
                unclipAncestors(box, panelLayout?.parent ?? listNode);

                const halo = haloComponent.createObject(ch, {}) as DockHalo;
                const indicator = indicatorOverlayComponent.createObject(ch, {}) as DockIndicator;
                st = dockStateComponent.createObject(ch, {
                    task: ch,
                    iconBox: box,
                    frameObj: frameItem,
                    indicator: indicator,
                    halo: halo
                }) as DockState;
                if (frameItem && frameItem.hasOwnProperty("prefix")) {
                    const stateRef = st;
                    frameItem["prefixChanged"].connect(() => {
                        root.updateTaskStateFlags(stateRef);
                        root.updateHoverState();
                    });
                }
                if (ch.hasOwnProperty("containsMouse")) {
                    ch["containsMouseChanged"].connect(() => {
                        root.updateHoverState();
                    });
                }
            } else {
                unclipAncestors(st.iconBox, panelLayout?.parent ?? listNode);
            }
            updateTaskStateFlags(st);
            nextStates.push(st);
        }

        trackedStates = nextStates;
        if (nextStates.length !== lastLoggedCount) {
            lastLoggedCount = nextStates.length;
            const s0 = nextStates[0] as DockState;
            console.info("[LiquidGlass DockFX] attached tasks=" + nextStates.length
                + (s0 ? " task=" + Math.round(s0.task.width) + "x" + Math.round(s0.task.height)
                + " icon=" + Math.round(s0.iconBox.width) + "x" + Math.round(s0.iconBox.height) : ""));
        }
        updateHoverState();
    }

    function scanTaskManager() {
        const tmRoot = findTaskManagerRoot();
        if (!tmRoot) return;

        unclipAncestors(tmRoot, panelLayout?.parent ?? tmRoot);
        const listNode = findTaskListNode(tmRoot, 0);
        if (!listNode) return;

        if (watchedList !== listNode) {
            watchedList = listNode;
            listNode.clip = false;
            listHoverHandler = listHoverComponent.createObject(listNode, {}) as HoverHandler;
            const pillHost = listNode.parent ? listNode.parent : listNode;
            pillHost.clip = false;
            glidingPill = glidingPillComponent.createObject(pillHost, { hostList: listNode }) as DockGlidingPill;
            listNode.childrenChanged.connect(() => {
                rescanTimer.restart();
            });
        }
        bindTasksList(listNode);
    }

    function hasDynamicHover(tItem): bool {
        if (!tItem) return false;
        return tItem.hasOwnProperty("containsMouse") && tItem["containsMouse"] === true;
    }

    function updateHoverState() {
        const active = [];
        for (let i = 0; i < trackedStates.length; i++) {
            const s = trackedStates[i] as DockState;
            if (s && s.task && s.iconBox) {
                active.push(s);
            }
        }
        if (active.length === 0) {
            if (glidingPill) {
                glidingPill.targetTask = null;
            }
            return;
        }

        active.sort((a, b) => {
            if (Math.abs(a.task.y - b.task.y) > 8) return a.task.y - b.task.y;
            return a.task.x - b.task.x;
        });

        let cursorX = -1;
        let pointerActive = false;

        // Priority 1: z=50 per-task HoverHandler
        for (let i = 0; i < active.length; i++) {
            const st = active[i] as DockState;
            if (st.indicator && st.indicator.pointerHovered) {
                cursorX = st.task.x + st.indicator.pointerPos.x;
                pointerActive = true;
                break;
            }
        }
        // Priority 2: TaskList master HoverHandler (covers gaps between icons)
        if (!pointerActive && listHoverHandler && listHoverHandler.hovered) {
            cursorX = listHoverHandler.point.position.x;
            pointerActive = true;
        }
        // Priority 3: Task containsMouse or FrameSvgItem "hover" prefix (reliable behind ToolTipArea!)
        if (!pointerActive) {
            for (let i = 0; i < active.length; i++) {
                const st = active[i] as DockState;
                const tItem = st.task;
                const pfx = String(st.frameObj ? (st.frameObj.prefix ?? "") : "");
                const hoveredViaTask = root.hasDynamicHover(tItem) || (pfx.indexOf("hover") !== -1);
                if (hoveredViaTask) {
                    cursorX = tItem.x + tItem.width * 0.5;
                    pointerActive = true;
                    break;
                }
            }
        }

        let closestIdx = -1;
        let closestDist = 999999;
        if (pointerActive) {
            for (let i = 0; i < active.length; i++) {
                const cx = active[i].task.x + active[i].task.width * 0.5;
                const d = Math.abs(cursorX - cx);
                if (d < closestDist) {
                    closestDist = d;
                    closestIdx = i;
                }
            }
        }

        if (glidingPill) {
            glidingPill.targetTask = (pointerActive && closestIdx >= 0) ? active[closestIdx].task : null;
        }

        for (let i = 0; i < active.length; i++) {
            const st = active[i] as DockState;
            const t = st.task;
            const cx = t.x + t.width * 0.5;
            const slotW = Math.max(48, t.width);
            const normDist = pointerActive ? Math.abs(cursorX - cx) / slotW : 99;
            const isFocusedHover = pointerActive && i === closestIdx;

            if (st.indicator) {
                st.indicator.isHovered = isFocusedHover;
            }

            if (pointerActive && normDist < 2.2) {
                const wave = 0.5 * (1.0 + Math.cos(Math.PI * normDist / 2.2));
                t.z = Math.round(wave * 40);
                // Crisp 0.96x (~52px) aligned baseline rises cleanly to -7.0 @ 1.08w x 1.15h (+20% vertical pop)
                st.targetLift = -1.0 - 6.0 * wave;
                st.targetXScale = 0.96 + 0.12 * wave;
                st.targetYScale = 0.96 + 0.19 * wave;
            } else {
                t.z = 0;
                st.targetLift = -1.0;
                st.targetXScale = 0.96;
                st.targetYScale = 0.96;
            }
        }
    }

    Component.onCompleted: rescanTimer.start()
}
