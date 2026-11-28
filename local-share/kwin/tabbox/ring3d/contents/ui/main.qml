/*
 SPDX-License-Identifier: GPL-2.0-or-later
 */

import QtQuick
import Qt5Compat.GraphicalEffects
import QtQuick.Layouts
import QtQuick.Window

import org.kde.kirigami as Kirigami
import org.kde.plasma.components as PC3
import org.kde.kwin as KWin

KWin.TabBoxSwitcher {
    id: tabBox

    property bool enableBlur: true

    Window {
        id: window

        x: tabBox.screenGeometry.x
        y: tabBox.screenGeometry.y
        width: tabBox.screenGeometry.width
        height: tabBox.screenGeometry.height
        flags: Qt.ToolTip | Qt.BypassWindowManagerHint | Qt.FramelessWindowHint
        visible: false
        color: "transparent"

        property real revealProgress: 0
        Behavior on revealProgress {
            NumberAnimation {
                duration: 160
                easing.type: Easing.OutCubic
            }
        }

        // Blurred desktop background matching active screen & desktop
        KWin.DesktopBackground {
            activity: KWin.Workspace.currentActivity
            desktop: KWin.Workspace.currentDesktop
            outputName: window.screen.name
            opacity: window.revealProgress

            layer.enabled: true
            layer.effect: FastBlur {
                radius: enableBlur ? 36 : 0
                cached: true
            }
        }

        Rectangle {
            anchors.fill: parent
            color: Kirigami.Theme.backgroundColor
            opacity: (enableBlur ? 0.50 : 0.78) * window.revealProgress
        }

        Item {
            id: ringStage
            anchors.fill: parent
            focus: true
            opacity: window.revealProgress

            property int selectedIndex: 0
            property real orbitIndex: 0

            Behavior on orbitIndex {
                id: orbitBehavior
                SmoothedAnimation {
                    velocity: 8.5
                    maximumEasingTime: 145
                }
            }

            readonly property int total: cardRepeater.count

            // Fixed uniform 16:9 card dimensions across every window and tab count
            readonly property int cardW: Math.round(tabBox.screenGeometry.width * 0.28)
            readonly property int cardH: Math.round(cardW * 9 / 16)
            readonly property real scaleX: tabBox.screenGeometry.width / 1920.0
            readonly property int cardCenterY: Math.round((height - cardH) * 0.44)

            function moveOrbitTo(targetIdx, animate) {
                if (total <= 0) {
                    return;
                }
                if (!animate) {
                    orbitBehavior.enabled = false;
                    orbitIndex = targetIdx;
                    orbitBehavior.enabled = true;
                    return;
                }
                if (total === 2) {
                    // Toggle smoothly left <-> center <-> right without seam wraparound
                    orbitIndex = targetIdx;
                    return;
                }
                let currentMod = ((orbitIndex % total) + total) % total;
                let diff = targetIdx - currentMod;
                if (diff > total / 2) {
                    diff -= total;
                } else if (diff < -total / 2) {
                    diff += total;
                }
                orbitIndex = orbitIndex + diff;
            }

            function select(idx, animate) {
                if (idx < 0 || idx >= total) {
                    return;
                }
                selectedIndex = idx;
                moveOrbitTo(idx, animate);
                if (tabBox.currentIndex !== idx) {
                    tabBox.currentIndex = idx;
                }
            }

            // Compute level horizontal 3D carousel transform for a card offset rel in [-total/2, total/2]
            function computeCardLayout(rel, count) {
                if (count <= 1) {
                    return { x: 0, scale: 1.0, rotY: 0, z: 100, opacity: 1.0 };
                }
                if (count === 2) {
                    const a = Math.abs(rel);
                    return {
                        x: 390 * scaleX * rel,
                        scale: 1.0 - 0.16 * a,
                        rotY: -24 * rel,
                        z: 100 - 40 * a,
                        opacity: 1.0 - 0.10 * a
                    };
                }

                const a = Math.abs(rel);
                const sgn = rel >= 0 ? 1 : -1;

                if (count === 3) {
                    if (a <= 1.0) {
                        const s = Math.sin(a * Math.PI * 0.5);
                        return {
                            x: sgn * 410 * scaleX * s,
                            scale: 1.0 - 0.18 * a,
                            rotY: -sgn * 26 * s,
                            z: 100 - 45 * a,
                            opacity: 1.0 - 0.10 * a
                        };
                    }
                    const t = Math.min(1.0, (a - 1.0) / 0.5);
                    return {
                        x: sgn * 410 * scaleX * Math.cos(t * Math.PI * 0.5),
                        scale: 0.82 - 0.22 * t,
                        rotY: -sgn * 26 * (1.0 - t),
                        z: 55 - 115 * t,
                        opacity: Math.max(0.0, 0.90 * (1.0 - Math.pow(t, 1.1)))
                    };
                }

                if (count === 4) {
                    if (a <= 1.0) {
                        return {
                            x: sgn * 410 * scaleX * a,
                            scale: 1.0 - 0.18 * a,
                            rotY: -sgn * 26 * a,
                            z: 100 - 45 * a,
                            opacity: 1.0 - 0.10 * a
                        };
                    }
                    const t = Math.min(1.0, a - 1.0);
                    return {
                        x: sgn * 410 * scaleX * Math.cos(t * Math.PI * 0.5),
                        scale: 0.82 - 0.22 * t,
                        rotY: -sgn * 26 * Math.cos(t * Math.PI * 0.5),
                        z: 55 - 115 * t,
                        opacity: Math.max(0.0, 0.90 * Math.max(0.0, 1.0 - t / 0.85))
                    };
                }

                // 5+ windows: uncluttered 5-card level arc, outer cards curve behind & fade out
                if (a >= 2.48) {
                    return { x: sgn * 560 * scaleX, scale: 0.55, rotY: -sgn * 50, z: -60, opacity: 0.0 };
                }
                if (a <= 1.0) {
                    return {
                        x: sgn * 395 * scaleX * Math.sin(a * Math.PI * 0.5),
                        scale: 1.0 - 0.18 * a,
                        rotY: -sgn * 26 * a,
                        z: 100 - 40 * a,
                        opacity: 1.0 - 0.08 * a
                    };
                }
                if (a <= 2.0) {
                    const t = a - 1.0;
                    return {
                        x: sgn * (395 + 280 * Math.sin(t * Math.PI * 0.5)) * scaleX,
                        scale: 0.82 - 0.14 * t,
                        rotY: -sgn * (26 + 14 * t),
                        z: 60 - 40 * t,
                        opacity: 0.92 - 0.37 * t
                    };
                }
                const tail = (a - 2.0) / 0.48;
                return {
                    x: sgn * (675 - 105 * tail) * scaleX,
                    scale: 0.68 - 0.13 * tail,
                    rotY: -sgn * (40 + 10 * tail),
                    z: 20 - 80 * tail,
                    opacity: Math.max(0.0, 0.55 * (1.0 - tail))
                };
            }

            WheelHandler {
                orientation: Qt.Vertical
                onWheel: event => {
                    if (ringStage.total <= 1) return;
                    if (event.angleDelta.y > 0) {
                        ringStage.select((ringStage.selectedIndex - 1 + ringStage.total) % ringStage.total, true);
                    } else if (event.angleDelta.y < 0) {
                        ringStage.select((ringStage.selectedIndex + 1) % ringStage.total, true);
                    }
                }
            }

            Repeater {
                id: cardRepeater
                model: tabBox.model

                delegate: Item {
                    id: cardDelegate

                    required property int index
                    required property var windowId
                    required property var caption
                    required property var icon

                    readonly property bool isCurrent: index === ringStage.selectedIndex
                    readonly property real rawDiff: ringStage.total > 0
                        ? (((index - ringStage.orbitIndex) % ringStage.total + ringStage.total) % ringStage.total)
                        : 0
                    readonly property real rel: ringStage.total === 2
                        ? (index - ringStage.orbitIndex)
                        : (rawDiff > ringStage.total * 0.5 ? rawDiff - ringStage.total : rawDiff)

                    readonly property var layoutState: ringStage.computeCardLayout(rel, ringStage.total)

                    width: ringStage.cardW
                    height: ringStage.cardH
                    // Subpixel horizontal centerline for silky motion without integer-pixel stepping
                    x: (ringStage.width - ringStage.cardW) * 0.5 + layoutState.x
                    y: ringStage.cardCenterY
                    z: layoutState.z
                    scale: layoutState.scale
                    opacity: layoutState.opacity
                    visible: opacity > 0.01

                    transform: Rotation {
                        origin.x: cardDelegate.width * 0.5
                        origin.y: cardDelegate.height * 0.5
                        axis { x: 0; y: 1; z: 0 }
                        angle: cardDelegate.layoutState.rotY
                    }

                    // Card contents captured into SDF-rounded ShadowedTexture
                    Item {
                        id: cardContent
                        anchors.fill: parent

                        Rectangle {
                            anchors.fill: parent
                            color: Qt.rgba(0.08, 0.10, 0.14, 0.94)
                        }

                        KWin.WindowThumbnail {
                            id: thumbnail
                            wId: cardDelegate.windowId
                            readonly property real tw: implicitWidth > 0 ? implicitWidth : cardContent.width
                            readonly property real th: implicitHeight > 0 ? implicitHeight : cardContent.height
                            readonly property real fitScale: Math.min(cardContent.width / tw, cardContent.height / th)
                            width: Math.round(tw * fitScale)
                            height: Math.round(th * fitScale)
                            anchors.centerIn: parent
                        }

                        // Subtle corner app badge for instant recognition on side cards
                        Rectangle {
                            width: 38
                            height: 38
                            radius: 11
                            anchors.left: parent.left
                            anchors.bottom: parent.bottom
                            anchors.margins: 12
                            color: Qt.rgba(0.07, 0.08, 0.12, 0.78)
                            border.width: 1
                            border.color: Qt.rgba(1, 1, 1, 0.18)

                            Kirigami.Icon {
                                anchors.centerIn: parent
                                width: 24
                                height: 24
                                source: cardDelegate.icon
                            }
                        }
                    }

                    ShaderEffectSource {
                        id: cardTexture
                        sourceItem: cardContent
                        live: true
                        hideSource: true
                    }

                    Kirigami.ShadowedTexture {
                        anchors.fill: parent
                        source: cardTexture
                        radius: 28
                        color: "transparent"
                        border.width: cardDelegate.isCurrent ? 3 : 1.5
                        border.color: cardDelegate.isCurrent
                            ? Kirigami.Theme.highlightColor
                            : Qt.rgba(1, 1, 1, 0.24)
                        shadow.size: cardDelegate.isCurrent ? 18 : 8
                        shadow.yOffset: 4
                        shadow.color: Qt.rgba(0, 0, 0, cardDelegate.isCurrent ? 0.60 : 0.34)
                    }

                    MouseArea {
                        anchors.fill: parent
                        enabled: cardDelegate.opacity > 0.2
                        onClicked: {
                            if (cardDelegate.index === ringStage.selectedIndex) {
                                tabBox.model.activate(cardDelegate.index);
                            } else {
                                ringStage.select(cardDelegate.index, true);
                            }
                        }
                    }
                }
            }

            Keys.onLeftPressed: {
                if (total > 0) ringStage.select((ringStage.selectedIndex - 1 + total) % total, true);
            }
            Keys.onUpPressed: {
                if (total > 0) ringStage.select((ringStage.selectedIndex - 1 + total) % total, true);
            }
            Keys.onRightPressed: {
                if (total > 0) ringStage.select((ringStage.selectedIndex + 1) % total, true);
            }
            Keys.onDownPressed: {
                if (total > 0) ringStage.select((ringStage.selectedIndex + 1) % total, true);
            }
        }

        // Bottom pill with active window icon, title, and counter
        Rectangle {
            id: infoBar
            visible: ringStage.total > 0
            z: 200
            opacity: window.revealProgress
            radius: height * 0.5
            color: Qt.rgba(
                Kirigami.Theme.backgroundColor.r,
                Kirigami.Theme.backgroundColor.g,
                Kirigami.Theme.backgroundColor.b,
                0.80
            )
            border.width: 1
            border.color: Qt.rgba(1, 1, 1, 0.16)

            width: Math.min(tabBox.screenGeometry.width * 0.82, infoRow.implicitWidth + Kirigami.Units.gridUnit * 2.5)
            height: Kirigami.Units.iconSizes.large + Kirigami.Units.gridUnit

            anchors {
                horizontalCenter: parent.horizontalCenter
                bottom: parent.bottom
                bottomMargin: Kirigami.Units.gridUnit * 2.2
            }

            readonly property var activeCard: (ringStage.selectedIndex >= 0 && ringStage.selectedIndex < cardRepeater.count)
                ? cardRepeater.itemAt(ringStage.selectedIndex)
                : null

            RowLayout {
                id: infoRow
                anchors.centerIn: parent
                spacing: Kirigami.Units.smallSpacing * 2

                Kirigami.Icon {
                    source: infoBar.activeCard ? infoBar.activeCard.icon : ""
                    implicitWidth: Kirigami.Units.iconSizes.medium
                    implicitHeight: Kirigami.Units.iconSizes.medium
                    Layout.alignment: Qt.AlignVCenter
                }

                PC3.Label {
                    font.bold: true
                    font.pointSize: Math.round(Kirigami.Theme.defaultFont.pointSize * 1.35)
                    text: (infoBar.activeCard && infoBar.activeCard.caption) ? infoBar.activeCard.caption : ""
                    textFormat: Text.PlainText
                    maximumLineCount: 1
                    elide: Text.ElideMiddle
                    Layout.maximumWidth: tabBox.screenGeometry.width * 0.62
                    Layout.alignment: Qt.AlignVCenter
                }

                PC3.Label {
                    opacity: 0.65
                    text: ringStage.total > 0 ? " • " + (ringStage.selectedIndex + 1) + " / " + ringStage.total : ""
                    textFormat: Text.PlainText
                    Layout.alignment: Qt.AlignVCenter
                }
            }
        }

        Kirigami.PlaceholderMessage {
            anchors.centerIn: parent
            width: parent.width - Kirigami.Units.largeSpacing * 2
            icon.source: "edit-none"
            text: i18ndc("kwin", "@info:placeholder no entries in the task switcher", "No open windows")
            visible: ringStage.total === 0
        }

        onSceneGraphError: () => {}
    }

    onCurrentIndexChanged: {
        if (currentIndex < 0 || currentIndex === ringStage.selectedIndex) {
            return;
        }
        ringStage.select(currentIndex, window.visible);
    }

    onVisibleChanged: {
        if (visible) {
            const target = Math.max(0, tabBox.currentIndex);
            window.revealProgress = 0;
            if (ringStage.total > 1 && target !== 0) {
                ringStage.moveOrbitTo(0, false);
                window.visible = true;
                window.revealProgress = 1;
                ringStage.select(target, true);
            } else {
                ringStage.select(target, false);
                window.visible = true;
                window.revealProgress = 1;
            }
        } else {
            window.revealProgress = 0;
            window.visible = false;
        }
    }
}
