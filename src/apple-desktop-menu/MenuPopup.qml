pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import org.kde.kirigami as Kirigami

Item {
    id: root
    width: 260
    height: contentLayer.implicitHeight + 22
    focus: true

    readonly property int cornerRadius: 22
    // Context property injected by AppleMenuActions
    // qmllint disable unqualified
    readonly property var bridgeObj: typeof menuBridge !== "undefined" ? menuBridge : null
    // qmllint enable unqualified
    readonly property bool bridgeAvailable: bridgeObj !== null
    readonly property bool inEditMode: bridgeAvailable && bridgeObj.inEditMode
    readonly property bool canPasteNow: bridgeAvailable && bridgeObj.canPaste
    readonly property string pasteBadgeText: bridgeAvailable ? (bridgeObj.pasteLabel || "") : ""
    readonly property string wallNameText: bridgeAvailable ? (bridgeObj.wallpaperName || "") : ""

    property int hoveredIndex: -1
    property int keyboardIndex: -1
    property int pressedIndex: -1
    readonly property int activeIndex: hoveredIndex >= 0 ? hoveredIndex : keyboardIndex

    // Inline create drawer state ("none" | "folder" | "file")
    property string createMode: "none"
    property bool createError: false

    readonly property var entries: [
        { type: "item", id: "newFolder",  label: "New Folder",  icon: "folder-new",                    accent: "#38bdf8", badge: "" },
        { type: "item", id: "newFile",    label: "New File",    icon: "document-new",                  accent: "#60a5fa", badge: "" },
        { type: "item", id: "paste",      label: "Paste",       icon: "edit-paste",                    accent: "#34d399", requirePaste: true, badge: "paste" },
        { type: "sep" },
        { type: "item", id: "terminal",   label: "Terminal",    icon: "utilities-terminal",            accent: "#818cf8", hint: "Ctrl+Alt+T" },
        { type: "item", id: "krunner",    label: "Spotlight",   icon: "system-search",                 accent: "#38bdf8", hint: "Alt+Space" },
        { type: "item", id: "screenshot", label: "Screenshot",  icon: "accessories-screenshot-symbolic", accent: "#f472b6", hint: "Area" },
        { type: "item", id: "refresh",    label: "Refresh",     icon: "view-refresh",                  accent: "#2dd4bf", hint: "F5" },
        { type: "sep" },
        { type: "item", id: "wallpaper",  label: "Wallpaper",   icon: "preferences-desktop-wallpaper", accent: "#a78bfa", badge: "wallpaper" },
        { type: "item", id: "displays",   label: "Displays",    icon: "preferences-desktop-display",   accent: "#60a5fa", hint: "" },
        { type: "item", id: "editMode",   label: inEditMode ? "Done Editing" : "Edit Desktop", icon: "document-edit", accent: "#22d3ee", badge: "edit" },
        { type: "sep" },
        { type: "item", id: "lock",       label: "Lock Screen", icon: "system-lock-screen",            accent: "#fb7185", hint: "Ctrl+Alt+L" }
    ]

    function isEntryEnabled(entry) {
        if (!entry || entry.type !== "item") {
            return false;
        }
        return !(entry.requirePaste && !root.canPasteNow);
    }

    function moveSelection(delta) {
        let idx = activeIndex;
        for (let step = 0; step < entries.length; ++step) {
            idx = (idx + delta + entries.length) % entries.length;
            if (isEntryEnabled(entries[idx])) {
                hoveredIndex = -1;
                keyboardIndex = idx;
                return;
            }
        }
    }

    function activateEntry(idx) {
        if (idx < 0 || idx >= entries.length) {
            return;
        }
        const entry = entries[idx];
        if (!isEntryEnabled(entry)) {
            return;
        }
        if (entry.id === "newFolder") {
            openCreateSheet("folder");
            return;
        }
        if (entry.id === "newFile") {
            openCreateSheet("file");
            return;
        }
        if (bridgeAvailable) {
            bridgeObj.triggerItem(entry.id);
        }
    }

    function openCreateSheet(mode) {
        createMode = mode;
        createError = false;
        const defaultName = mode === "folder" ? "New Folder" : "untitled.txt";
        createInput.text = defaultName;
        if (bridgeAvailable) {
            bridgeObj.focusWindowForInput();
        }
        focusInputTimer.restart();
    }

    function submitCreate() {
        if (!bridgeAvailable) {
            return;
        }
        const ok = bridgeObj.createEntry(createMode, createInput.text);
        if (!ok) {
            createError = true;
            createInput.forceActiveFocus();
            return;
        }
        createMode = "none";
    }

    function activeRowLoader(): Item {
        if (activeIndex < 0 || activeIndex >= rowRepeater.count) {
            return null;
        }
        return rowRepeater.itemAt(activeIndex);
    }

    function updateHoverAtY(py) {
        for (let i = 0; i < rowRepeater.count; ++i) {
            const ldr = rowRepeater.itemAt(i);
            if (!ldr) {
                continue;
            }
            if (py >= ldr.y && py <= ldr.y + ldr.height) {
                const entry = entries[i];
                if (entry.type === "sep") {
                    return;
                }
                if (isEntryEnabled(entry)) {
                    root.keyboardIndex = -1;
                    root.hoveredIndex = i;
                } else {
                    root.hoveredIndex = -1;
                }
                return;
            }
        }
    }

    Timer {
        id: focusInputTimer
        interval: 20
        repeat: false
        onTriggered: {
            if (root.createMode === "none") {
                return;
            }
            createInput.forceActiveFocus();
            if (root.createMode === "file") {
                const dotIdx = createInput.text.lastIndexOf(".");
                if (dotIdx > 0) {
                    createInput.select(0, dotIdx);
                    return;
                }
            }
            createInput.selectAll();
        }
    }

    Connections {
        target: root.bridgeAvailable ? root.bridgeObj : null
        function onMenuOpened() {
            root.createMode = "none";
            root.createError = false;
            root.hoveredIndex = -1;
            root.keyboardIndex = -1;
            root.pressedIndex = -1;
            root.forceActiveFocus();
        }
    }

    Keys.onPressed: function(event) {
        if (root.createMode !== "none") {
            if (event.key === Qt.Key_Escape) {
                root.createMode = "none";
                root.forceActiveFocus();
                event.accepted = true;
            }
            return;
        }
        if (event.key === Qt.Key_Escape) {
            if (root.bridgeAvailable) {
                root.bridgeObj.closeMenu();
            }
            event.accepted = true;
        } else if (event.key === Qt.Key_Down) {
            root.moveSelection(1);
            event.accepted = true;
        } else if (event.key === Qt.Key_Up) {
            root.moveSelection(-1);
            event.accepted = true;
        } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
            if (root.activeIndex >= 0) {
                root.activateEntry(root.activeIndex);
                event.accepted = true;
            }
        }
    }

    // Deep smoked obsidian-sapphire Liquid Glass surface: rich KWin blur + high contrast over light silk
    Rectangle {
        id: glassShell
        anchors.fill: parent
        radius: root.cornerRadius
        antialiasing: true
        gradient: Gradient {
            GradientStop { position: 0.0; color: "#a0111520" }
            GradientStop { position: 0.48; color: "#960b0e16" }
            GradientStop { position: 1.0; color: "#a807090f" }
        }

        // Clipped static procedural glass sheen & asymmetric rim catchlight (painted once)
        Canvas {
            id: glassOpticsCanvas
            anchors.fill: parent
            renderStrategy: Canvas.Cooperative

            onWidthChanged: requestPaint()
            onHeightChanged: requestPaint()

            onPaint: {
                const ctx = getContext("2d");
                const w = width;
                const h = height;
                const r = root.cornerRadius;
                if (w <= 0 || h <= 0) {
                    return;
                }

                ctx.clearRect(0, 0, w, h);
                ctx.save();

                ctx.beginPath();
                ctx.moveTo(r, 0);
                ctx.lineTo(w - r, 0);
                ctx.arcTo(w, 0, w, r, r);
                ctx.lineTo(w, h - r);
                ctx.arcTo(w, h, w - r, h, r);
                ctx.lineTo(r, h);
                ctx.arcTo(0, h, 0, h - r, r);
                ctx.lineTo(0, r);
                ctx.arcTo(0, 0, r, 0, r);
                ctx.closePath();
                ctx.clip();

                // Whisper subtle upper-left sheen without washing out foreground text
                const diag = ctx.createLinearGradient(0, 0, w * 0.85, h * 0.55);
                diag.addColorStop(0.0, "rgba(224, 242, 254, 0.055)");
                diag.addColorStop(0.35, "rgba(191, 219, 254, 0.015)");
                diag.addColorStop(1.0, "rgba(255, 255, 255, 0.0)");
                ctx.fillStyle = diag;
                ctx.fillRect(0, 0, w, h);

                // Feathered top curved meniscus gloss
                const topGloss = ctx.createLinearGradient(0, 0, 0, 24);
                topGloss.addColorStop(0.0, "rgba(255, 255, 255, 0.16)");
                topGloss.addColorStop(0.30, "rgba(224, 242, 254, 0.045)");
                topGloss.addColorStop(1.0, "rgba(255, 255, 255, 0.0)");
                ctx.fillStyle = topGloss;
                ctx.fillRect(0, 0, w, 24);

                // Soft lower internal bounce glow
                const botGloss = ctx.createLinearGradient(0, h - 20, 0, h);
                botGloss.addColorStop(0.0, "rgba(147, 197, 253, 0.0)");
                botGloss.addColorStop(0.65, "rgba(191, 219, 254, 0.025)");
                botGloss.addColorStop(1.0, "rgba(255, 255, 255, 0.075)");
                ctx.fillStyle = botGloss;
                ctx.fillRect(0, h - 20, w, 20);

                // Inward feathered side lens sheen
                const leftSheen = ctx.createLinearGradient(0, 0, 12, 0);
                leftSheen.addColorStop(0.0, "rgba(255, 255, 255, 0.09)");
                leftSheen.addColorStop(0.4, "rgba(219, 234, 254, 0.02)");
                leftSheen.addColorStop(1.0, "rgba(255, 255, 255, 0.0)");
                ctx.fillStyle = leftSheen;
                ctx.fillRect(0, 0, 12, h);

                const rightSheen = ctx.createLinearGradient(w - 12, 0, w, 0);
                rightSheen.addColorStop(0.0, "rgba(255, 255, 255, 0.0)");
                rightSheen.addColorStop(0.6, "rgba(219, 234, 254, 0.02)");
                rightSheen.addColorStop(1.0, "rgba(255, 255, 255, 0.09)");
                ctx.fillStyle = rightSheen;
                ctx.fillRect(w - 12, 0, 12, h);

                // Asymmetric diagonal optical corner catchlight
                const rim = ctx.createLinearGradient(0, 0, w, h);
                rim.addColorStop(0.0, "rgba(255, 255, 255, 0.28)");
                rim.addColorStop(0.22, "rgba(224, 242, 254, 0.10)");
                rim.addColorStop(0.50, "rgba(255, 255, 255, 0.02)");
                rim.addColorStop(0.80, "rgba(191, 219, 254, 0.07)");
                rim.addColorStop(1.0, "rgba(255, 255, 255, 0.15)");
                ctx.strokeStyle = rim;
                ctx.lineWidth = 1.3;
                ctx.beginPath();
                const inset = 0.65;
                const ri = r - inset;
                ctx.moveTo(inset + ri, inset);
                ctx.lineTo(w - inset - ri, inset);
                ctx.arcTo(w - inset, inset, w - inset, inset + ri, ri);
                ctx.lineTo(w - inset, h - inset - ri);
                ctx.arcTo(w - inset, h - inset, w - inset - ri, h - inset, ri);
                ctx.lineTo(inset + ri, h - inset);
                ctx.arcTo(inset, h - inset, inset, h - inset - ri, ri);
                ctx.lineTo(inset, inset + ri);
                ctx.arcTo(inset, inset, inset + ri, inset, ri);
                ctx.closePath();
                ctx.stroke();

                ctx.restore();
            }
        }

        // Pre-baked static GPU spotlight texture behind the gliding pill (zero repaints during hover)
        Canvas {
            id: pointerAuraCanvas
            x: 10
            width: parent.width - 20
            height: 68
            y: Math.max(4, Math.min(parent.height - height - 4, liquidPill.y + (liquidPill.height - height) * 0.5))
            opacity: liquidPill.opacity
            renderStrategy: Canvas.Cooperative

            onWidthChanged: requestPaint()
            onPaint: {
                const ctx = getContext("2d");
                const w = width;
                const h = height;
                if (w <= 0 || h <= 0) {
                    return;
                }
                ctx.clearRect(0, 0, w, h);
                const rad = ctx.createRadialGradient(w * 0.48, h * 0.5, 4, w * 0.48, h * 0.5, h * 0.49);
                rad.addColorStop(0.0, "rgba(191, 219, 254, 0.09)");
                rad.addColorStop(0.55, "rgba(147, 197, 253, 0.03)");
                rad.addColorStop(1.0, "rgba(255, 255, 255, 0.0)");
                ctx.fillStyle = rad;
                ctx.fillRect(0, 0, w, h);
            }
        }

        // Gliding Liquid Selection Pill behind menu rows
        Rectangle {
            id: liquidPill
            readonly property Item targetRow: root.activeRowLoader()
            readonly property bool pillShown: root.createMode === "none" && root.activeIndex >= 0 && targetRow !== null
            property bool animateSlide: false

            x: 10
            width: parent.width - 20
            height: targetRow ? targetRow.height : 34
            y: targetRow ? (contentLayer.y + listHost.y + targetRow.y) : 38
            radius: 12
            antialiasing: true
            opacity: pillShown ? 1.0 : 0.0
            scale: root.pressedIndex >= 0 ? 0.985 : 1.0

            gradient: Gradient {
                GradientStop { position: 0.0; color: "#4478a8ff" }
                GradientStop { position: 0.40; color: "#2c6094f6" }
                GradientStop { position: 1.0; color: "#203b82f6" }
            }

            Behavior on y {
                enabled: liquidPill.animateSlide
                NumberAnimation { duration: 85; easing.type: Easing.OutQuad }
            }
            Behavior on opacity {
                NumberAnimation { duration: 80; easing.type: Easing.OutCubic }
            }
            Behavior on scale {
                NumberAnimation { duration: 75; easing.type: Easing.OutCubic }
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
                    if (liquidPill.pillShown) {
                        liquidPill.animateSlide = true;
                    }
                }
            }
        }

        // Foreground Menu Content
        ColumnLayout {
            id: contentLayer
            anchors {
                top: parent.top
                left: parent.left
                right: parent.right
                topMargin: 11
                leftMargin: 10
                rightMargin: 10
            }
            spacing: 5
            opacity: root.createMode === "none" ? 1.0 : 0.0
            enabled: root.createMode === "none"

            Behavior on opacity {
                NumberAnimation { duration: 120; easing.type: Easing.OutCubic }
            }

            // Clean eyebrow bar
            RowLayout {
                Layout.fillWidth: true
                Layout.leftMargin: 9
                Layout.rightMargin: 9
                Layout.bottomMargin: 1
                spacing: 6

                Text {
                    text: "DESKTOP"
                    color: "#a8c4e8"
                    font.family: "Adwaita Sans"
                    font.pixelSize: 10
                    font.weight: Font.DemiBold
                    font.letterSpacing: 1.7
                }

                Item { Layout.fillWidth: true }

                Rectangle {
                    visible: root.inEditMode || root.canPasteNow
                    implicitWidth: statusText.implicitWidth + 14
                    implicitHeight: 17
                    radius: 8.5
                    color: root.inEditMode ? "#3822d3ee" : "#3434d399"
                    antialiasing: true

                    RowLayout {
                        anchors.centerIn: parent
                        spacing: 5

                        Rectangle {
                            Layout.preferredWidth: 5
                            Layout.preferredHeight: 5
                            radius: 2.5
                            color: root.inEditMode ? "#67e8f9" : "#6ee7b7"
                        }

                        Text {
                            id: statusText
                            text: root.inEditMode ? "Editing" : "Clipboard"
                            color: root.inEditMode ? "#ecfeff" : "#ecfdf5"
                            font.family: "Adwaita Sans"
                            font.pixelSize: 10
                            font.weight: Font.DemiBold
                        }
                    }
                }
            }

            Item {
                id: listHost
                Layout.fillWidth: true
                implicitHeight: cardCol.implicitHeight

                HoverHandler {
                    id: listHover
                    enabled: root.createMode === "none"
                    onPointChanged: {
                        if (hovered) {
                            root.updateHoverAtY(point.position.y);
                        }
                    }
                    onHoveredChanged: {
                        if (!hovered) {
                            root.hoveredIndex = -1;
                        } else {
                            root.updateHoverAtY(point.position.y);
                        }
                    }
                }

                ColumnLayout {
                    id: cardCol
                    anchors {
                        left: parent.left
                        right: parent.right
                        top: parent.top
                    }
                    spacing: 1

                    Repeater {
                        id: rowRepeater
                        model: root.entries
                        delegate: Loader {
                            id: rowLoader
                            required property var modelData
                            required property int index
                            Layout.fillWidth: true
                            sourceComponent: modelData.type === "sep" ? sepComp : rowComp
                            onLoaded: {
                                if (item && modelData.type !== "sep") {
                                    item.entry = modelData;
                                    item.rowIndex = index;
                                }
                            }
                        }
                    }
                }
            }
        }

        // Inline Frosted Create Overlay (zero clunky dialog popups)
        Item {
            id: createSheet
            anchors {
                fill: parent
                margins: 16
            }
            visible: opacity > 0.01
            opacity: root.createMode !== "none" ? 1.0 : 0.0
            enabled: root.createMode !== "none"

            Behavior on opacity {
                NumberAnimation { duration: 140; easing.type: Easing.OutCubic }
            }

            ColumnLayout {
                anchors {
                    left: parent.left
                    right: parent.right
                    verticalCenter: parent.verticalCenter
                }
                spacing: 13

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 10

                    Rectangle {
                        Layout.preferredWidth: 32
                        Layout.preferredHeight: 32
                        radius: 9
                        color: root.createMode === "folder" ? "#3638bdf8" : "#3660a5fa"
                        antialiasing: true

                        Kirigami.Icon {
                            anchors.centerIn: parent
                            width: 18
                            height: 18
                            source: root.createMode === "folder" ? "folder-new" : "document-new"
                        }
                    }

                    ColumnLayout {
                        spacing: 1
                        Text {
                            text: root.createMode === "folder" ? "New Folder" : "New File"
                            color: "#ffffff"
                            font.family: "Adwaita Sans"
                            font.pixelSize: 15
                            font.weight: Font.DemiBold
                        }
                        Text {
                            text: "Create on ~/Desktop"
                            color: "#a8c4e8"
                            font.family: "Adwaita Sans"
                            font.pixelSize: 11
                        }
                    }
                }

                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: 36
                    radius: 11
                    color: root.createError ? "#3cf87171" : "#22ffffff"
                    border.width: 1
                    border.color: root.createError ? "#aafca5a5" : (createInput.activeFocus ? "#77bae6fd" : "#2effffff")
                    antialiasing: true

                    TextInput {
                        id: createInput
                        anchors {
                            fill: parent
                            leftMargin: 12
                            rightMargin: 12
                        }
                        verticalAlignment: TextInput.AlignVCenter
                        color: "#ffffff"
                        selectionColor: "#6638bdf8"
                        selectedTextColor: "#ffffff"
                        font.family: "Adwaita Sans"
                        font.pixelSize: 14
                        clip: true
                        onTextChanged: root.createError = false
                        Keys.onReturnPressed: root.submitCreate()
                        Keys.onEnterPressed: root.submitCreate()
                        Keys.onEscapePressed: function(event) {
                            root.createMode = "none";
                            root.forceActiveFocus();
                            event.accepted = true;
                        }
                    }
                }

                RowLayout {
                    Layout.fillWidth: true
                    visible: root.createMode === "file"
                    spacing: 6

                    Repeater {
                        model: [".txt", ".md", ".sh", ".json"]
                        delegate: Rectangle {
                            id: extChip
                            required property string modelData
                            implicitWidth: extTxt.implicitWidth + 16
                            implicitHeight: 24
                            radius: 8
                            color: extMa.containsMouse ? "#3cffffff" : "#1effffff"
                            antialiasing: true

                            Text {
                                id: extTxt
                                anchors.centerIn: parent
                                text: extChip.modelData
                                color: "#eef4ff"
                                font.family: "Adwaita Sans"
                                font.pixelSize: 11
                                font.weight: Font.Medium
                            }

                            MouseArea {
                                id: extMa
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    const txt = createInput.text.trim();
                                    const dot = txt.lastIndexOf(".");
                                    const stem = dot > 0 ? txt.slice(0, dot) : (txt.length > 0 ? txt : "untitled");
                                    createInput.text = stem + extChip.modelData;
                                    createInput.forceActiveFocus();
                                    createInput.select(0, stem.length);
                                }
                            }
                        }
                    }
                }

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 8

                    Rectangle {
                        Layout.fillWidth: true
                        implicitHeight: 34
                        radius: 11
                        color: cancelMa.containsMouse ? "#30ffffff" : "#1cffffff"
                        antialiasing: true

                        Text {
                            anchors.centerIn: parent
                            text: "Cancel"
                            color: "#e2e8f0"
                            font.family: "Adwaita Sans"
                            font.pixelSize: 13
                            font.weight: Font.Medium
                        }

                        MouseArea {
                            id: cancelMa
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                root.createMode = "none";
                                root.forceActiveFocus();
                            }
                        }
                    }

                    Rectangle {
                        Layout.fillWidth: true
                        implicitHeight: 34
                        radius: 11
                        gradient: Gradient {
                            GradientStop { position: 0.0; color: okMa.containsMouse ? "#c860a5fa" : "#aa38bdf8" }
                            GradientStop { position: 1.0; color: okMa.containsMouse ? "#c83b82f6" : "#aa2563eb" }
                        }
                        antialiasing: true

                        Text {
                            anchors.centerIn: parent
                            text: "Create"
                            color: "#ffffff"
                            font.family: "Adwaita Sans"
                            font.pixelSize: 13
                            font.weight: Font.DemiBold
                        }

                        MouseArea {
                            id: okMa
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.submitCreate()
                        }
                    }
                }
            }
        }
    }

    Component {
        id: sepComp
        Item {
            implicitHeight: 9
            Rectangle {
                anchors {
                    verticalCenter: parent.verticalCenter
                    left: parent.left
                    right: parent.right
                    leftMargin: 10
                    rightMargin: 10
                }
                height: 1
                gradient: Gradient {
                    orientation: Gradient.Horizontal
                    GradientStop { position: 0.0; color: "#00ffffff" }
                    GradientStop { position: 0.25; color: "#28ffffff" }
                    GradientStop { position: 0.75; color: "#28ffffff" }
                    GradientStop { position: 1.0; color: "#00ffffff" }
                }
            }
        }
    }

    Component {
        id: rowComp
        Item {
            id: rowItem
            property var entry: ({})
            property int rowIndex: -1

            readonly property bool enabledItem: !(entry.requirePaste && !root.canPasteNow)
            readonly property bool isHighlighted: enabledItem && (root.activeIndex === rowIndex)

            implicitHeight: 34

            RowLayout {
                anchors {
                    fill: parent
                    leftMargin: 8
                    rightMargin: 10
                }
                spacing: 10

                // Dark smoked frosted squircle well so icons stay sharp over bright backdrops
                Rectangle {
                    Layout.preferredWidth: 24
                    Layout.preferredHeight: 24
                    radius: 8
                    antialiasing: true
                    color: rowItem.isHighlighted
                        ? "#5c1e293b"
                        : (rowItem.enabledItem ? "#4a0b0f17" : "#22090c12")
                    scale: rowItem.isHighlighted ? 1.08 : 1.0

                    Rectangle {
                        anchors.fill: parent
                        radius: 8
                        color: rowItem.entry.accent || "#ffffff"
                        opacity: rowItem.isHighlighted ? 0.26 : (rowItem.enabledItem ? 0.12 : 0.0)
                        Behavior on opacity {
                            NumberAnimation { duration: 120; easing.type: Easing.OutCubic }
                        }
                    }

                    Kirigami.Icon {
                        anchors.centerIn: parent
                        width: 16
                        height: 16
                        source: rowItem.entry.icon || ""
                        opacity: rowItem.enabledItem ? 1.0 : 0.36
                    }

                    Behavior on scale {
                        NumberAnimation { duration: 170; easing.type: Easing.OutBack; easing.overshoot: 1.5 }
                    }
                    Behavior on color {
                        ColorAnimation { duration: 110 }
                    }
                }

                Text {
                    Layout.fillWidth: true
                    text: rowItem.entry.label || ""
                    color: rowItem.enabledItem
                        ? (rowItem.isHighlighted ? "#ffffff" : "#f5f8ff")
                        : "#68cbd5e1"
                    font.family: "Adwaita Sans"
                    font.pixelSize: 15
                    font.weight: rowItem.isHighlighted ? Font.DemiBold : Font.Medium
                    elide: Text.ElideRight
                    verticalAlignment: Text.AlignVCenter
                }

                Rectangle {
                    id: badgePill
                    readonly property string pillLabel: {
                        if (rowItem.entry.badge === "paste" && root.canPasteNow) {
                            return root.pasteBadgeText;
                        }
                        if (rowItem.entry.badge === "wallpaper" && root.wallNameText.length > 0) {
                            return root.wallNameText;
                        }
                        if (rowItem.entry.badge === "edit" && root.inEditMode) {
                            return "Active";
                        }
                        return "";
                    }
                    visible: pillLabel.length > 0
                    implicitWidth: pillLbl.implicitWidth + 12
                    implicitHeight: 18
                    radius: 9
                    color: rowItem.entry.badge === "edit"
                        ? "#3b22d3ee"
                        : (rowItem.isHighlighted ? "#30ffffff" : "#1e070a10")
                    antialiasing: true

                    Text {
                        id: pillLbl
                        anchors.centerIn: parent
                        text: badgePill.pillLabel
                        color: rowItem.entry.badge === "edit"
                            ? "#a5f3fc"
                            : (rowItem.isHighlighted ? "#ffffff" : "#b8cce8")
                        font.family: "Adwaita Sans"
                        font.pixelSize: 11
                        font.weight: Font.Medium
                    }
                }

                Text {
                    visible: !!(rowItem.entry.hint && rowItem.entry.hint.length > 0)
                    text: rowItem.entry.hint || ""
                    color: rowItem.isHighlighted ? "#e2eeff" : "#9db8de"
                    font.family: "Adwaita Sans"
                    font.pixelSize: 11
                    font.weight: Font.Medium
                }
            }

            MouseArea {
                anchors.fill: parent
                hoverEnabled: false
                enabled: rowItem.enabledItem
                cursorShape: rowItem.enabledItem ? Qt.PointingHandCursor : Qt.ArrowCursor
                onPressed: root.pressedIndex = rowItem.rowIndex
                onReleased: {
                    if (root.pressedIndex === rowItem.rowIndex) {
                        root.pressedIndex = -1;
                    }
                }
                onCanceled: {
                    if (root.pressedIndex === rowItem.rowIndex) {
                        root.pressedIndex = -1;
                    }
                }
                onClicked: root.activateEntry(rowItem.rowIndex)
            }
        }
    }
}
