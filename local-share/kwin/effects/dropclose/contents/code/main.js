/*
 SPDX-License-Identifier: GPL-2.0-or-later
 */

"use strict";

const blacklist = {
    "ksmserver ksmserver": [],
    "ksmserver-logout-greeter ksmserver-logout-greeter": [],
    "ksplashqml ksplashqml": [],
    "spectacle org.kde.spectacle": ["region-editor"],
};

class DropCloseEffect {
    constructor() {
        effect.configChanged.connect(this.loadConfig.bind(this));
        effect.animationEnded.connect(this.cleanupForcedRoles.bind(this));
        effects.windowClosed.connect(this.slotWindowClosed.bind(this));
        effects.windowDataChanged.connect(this.slotWindowDataChanged.bind(this));

        this.loadConfig();
    }

    loadConfig() {
        const defaultDuration = 260;
        const duration = effect.readConfig("Duration", defaultDuration) || defaultDuration;
        this.duration = animationTime(duration);
        this.dropDistance = effect.readConfig("DropDistance", 190);
        this.outScale = effect.readConfig("OutScale", 0.84);
    }

    static isDropWindow(window) {
        if (window.windowClass === "plasmashell plasmashell"
                || window.windowClass === "plasmashell org.kde.plasmashell") {
            return window.hasDecoration;
        }

        const blacklistedTags = blacklist[window.windowClass];
        if (blacklistedTags && (blacklistedTags.length === 0 || blacklistedTags.includes(window.tag))) {
            return false;
        }

        if (window.popupWindow || window.lockScreen || window.outline || !window.managed) {
            return false;
        }

        if (window.hasDecoration) {
            return true;
        }

        return window.normalWindow || window.dialog;
    }

    setupForcedRoles(window) {
        window.setData(Effect.WindowForceBackgroundContrastRole, true);
        window.setData(Effect.WindowForceBlurRole, true);
    }

    cleanupForcedRoles(window) {
        window.setData(Effect.WindowForceBackgroundContrastRole, null);
        window.setData(Effect.WindowForceBlurRole, null);
    }

    slotWindowClosed(window) {
        if (effects.hasActiveFullScreenEffect) {
            return;
        }
        if (!DropCloseEffect.isDropWindow(window)) {
            return;
        }
        if (!window.visible || window.skipsCloseAnimation) {
            return;
        }
        if (!effect.grab(window, Effect.WindowClosedGrabRole)) {
            return;
        }

        this.setupForcedRoles(window);
        window.dropOutAnimation = animate({
            window: window,
            curve: QEasingCurve.InCubic,
            duration: this.duration,
            animations: [
                {
                    type: Effect.Translation,
                    from: { value1: 0, value2: 0 },
                    to: { value1: 0, value2: this.dropDistance }
                },
                {
                    type: Effect.Scale,
                    from: 1.0,
                    to: this.outScale
                },
                {
                    type: Effect.Opacity,
                    from: 1.0,
                    to: 0.0
                }
            ]
        });
    }

    slotWindowDataChanged(window, role) {
        if (role === Effect.WindowClosedGrabRole) {
            if (window.dropOutAnimation && effect.isGrabbed(window, role)) {
                cancel(window.dropOutAnimation);
                delete window.dropOutAnimation;
                this.cleanupForcedRoles(window);
            }
        }
    }
}

new DropCloseEffect();
