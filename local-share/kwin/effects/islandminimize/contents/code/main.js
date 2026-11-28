/*
    SPDX-License-Identifier: GPL-2.0-or-later
*/

"use strict";

var islandMinimizeEffect = {
    duration: animationTime(250),
    activeApps: [],

    loadConfig: function () {
        islandMinimizeEffect.duration = animationTime(250);
        const raw = String(effect.readConfig("ActiveMediaApps", "") || "");
        islandMinimizeEffect.activeApps = raw
            .split(",")
            .map(function (s) { return s.trim().toLowerCase(); })
            .filter(function (s) { return s.length > 0; });
    },

    isMediaIslandWindow: function (window) {
        if (!window || !islandMinimizeEffect.activeApps || islandMinimizeEffect.activeApps.length === 0) {
            return false;
        }
        // Only animate normal / dialog app windows to Dynamic Island (never panels/docks/popups)
        if (window.dock || window.desktopWindow || window.popupWindow || window.splash) {
            return false;
        }
        const hay = ((window.windowClass || "") + " " + (window.caption || "")).toLowerCase();
        for (let i = 0; i < islandMinimizeEffect.activeApps.length; i++) {
            if (hay.indexOf(islandMinimizeEffect.activeApps[i]) !== -1) {
                return true;
            }
        }
        return false;
    },

    targetRectForWindow: function (window) {
        if (islandMinimizeEffect.isMediaIslandWindow(window) && window.screen && window.screen.geometry) {
            const area = window.screen.geometry;
            return {
                x: area.x + Math.round(area.width / 2) - 65,
                y: area.y + 8,
                width: 130,
                height: 28,
                toIsland: true
            };
        }
        const iconRect = window.iconGeometry;
        if (iconRect && iconRect.width > 0 && iconRect.height > 0) {
            return {
                x: iconRect.x,
                y: iconRect.y,
                width: iconRect.width,
                height: iconRect.height,
                toIsland: false
            };
        }
        if (window.screen && window.screen.geometry) {
            const area = window.screen.geometry;
            return {
                x: area.x + Math.round(area.width / 2) - 24,
                y: area.y + area.height - 56,
                width: 48,
                height: 48,
                toIsland: false
            };
        }
        return null;
    },

    slotWindowMinimized: function (window) {
        if (effects.hasActiveFullScreenEffect) {
            return;
        }
        const targetRect = islandMinimizeEffect.targetRectForWindow(window);
        if (!targetRect) {
            return;
        }

        if (window.unminimizeAnimation) {
            if (redirect(window.unminimizeAnimation, Effect.Backward)) {
                return;
            }
            cancel(window.unminimizeAnimation);
            delete window.unminimizeAnimation;
        }

        if (window.minimizeAnimation) {
            if (redirect(window.minimizeAnimation, Effect.Forward)) {
                return;
            }
            cancel(window.minimizeAnimation);
        }

        const windowRect = window.geometry;
        window.islandMinTarget = targetRect;
        window.setData(Effect.WindowForceBlurRole, true);

        window.minimizeAnimation = animate({
            window: window,
            curve: targetRect.toIsland ? QEasingCurve.InOutCubic : QEasingCurve.InCubic,
            duration: targetRect.toIsland ? Math.round(islandMinimizeEffect.duration * 1.15) : islandMinimizeEffect.duration,
            keepAlive: false,
            animations: [
                {
                    type: Effect.Size,
                    from: { value1: windowRect.width, value2: windowRect.height },
                    to: { value1: targetRect.width, value2: targetRect.height }
                },
                {
                    type: Effect.Translation,
                    from: { value1: 0.0, value2: 0.0 },
                    to: {
                        value1: targetRect.x - windowRect.x - (windowRect.width - targetRect.width) / 2,
                        value2: targetRect.y - windowRect.y - (windowRect.height - targetRect.height) / 2
                    }
                },
                {
                    type: Effect.Opacity,
                    from: 1.0,
                    to: 0.0
                }
            ]
        });
    },

    slotWindowUnminimized: function (window) {
        if (effects.hasActiveFullScreenEffect) {
            return;
        }
        const targetRect = window.islandMinTarget || islandMinimizeEffect.targetRectForWindow(window);
        delete window.islandMinTarget;
        if (!targetRect) {
            return;
        }

        if (window.minimizeAnimation) {
            if (redirect(window.minimizeAnimation, Effect.Backward)) {
                return;
            }
            cancel(window.minimizeAnimation);
            delete window.minimizeAnimation;
        }

        if (window.unminimizeAnimation) {
            if (redirect(window.unminimizeAnimation, Effect.Forward)) {
                return;
            }
            cancel(window.unminimizeAnimation);
        }

        const windowRect = window.geometry;
        window.setData(Effect.WindowForceBlurRole, true);

        window.unminimizeAnimation = animate({
            window: window,
            curve: QEasingCurve.OutCubic,
            duration: islandMinimizeEffect.duration,
            keepAlive: false,
            animations: [
                {
                    type: Effect.Size,
                    from: { value1: targetRect.width, value2: targetRect.height },
                    to: { value1: windowRect.width, value2: windowRect.height }
                },
                {
                    type: Effect.Translation,
                    from: {
                        value1: targetRect.x - windowRect.x - (windowRect.width - targetRect.width) / 2,
                        value2: targetRect.y - windowRect.y - (windowRect.height - targetRect.height) / 2
                    },
                    to: { value1: 0.0, value2: 0.0 }
                },
                {
                    type: Effect.Opacity,
                    from: 0.0,
                    to: 1.0
                }
            ]
        });
    },

    restoreForceBlurState: function (window) {
        if (window) {
            window.setData(Effect.WindowForceBlurRole, null);
        }
    },

    slotWindowAdded: function (window) {
        window.minimizedChanged.connect(function () {
            if (window.minimized) {
                islandMinimizeEffect.slotWindowMinimized(window);
            } else {
                islandMinimizeEffect.slotWindowUnminimized(window);
            }
        });
    },

    init: function () {
        islandMinimizeEffect.loadConfig();
        effect.configChanged.connect(islandMinimizeEffect.loadConfig);
        effect.animationEnded.connect(islandMinimizeEffect.restoreForceBlurState);
        effects.windowAdded.connect(islandMinimizeEffect.slotWindowAdded);
        for (const window of effects.stackingOrder) {
            islandMinimizeEffect.slotWindowAdded(window);
        }
    }
};

islandMinimizeEffect.init();
