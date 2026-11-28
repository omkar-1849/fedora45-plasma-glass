/*
    SPDX-License-Identifier: GPL-2.0-or-later
*/

"use strict";

const blacklist = [
    "ksmserver ksmserver",
    "ksmserver-logout-greeter ksmserver-logout-greeter",
    "kscreenlocker_greet kscreenlocker_greet",
    "ksplashqml ksplashqml",
];

function isPopupWindow(window) {
    if (blacklist.indexOf(window.windowClass) !== -1) {
        return false;
    }

    if (window.popupWindow || window.outline) {
        return true;
    }

    if (!window.managed) {
        if (window.utility) {
            return false;
        }
        return true;
    }

    if (window.splash || window.toolbar || window.onScreenDisplay || window.appletPopup) {
        return true;
    }

    return false;
}

class ApplePopupsEffect {
    constructor() {
        effect.configChanged.connect(this.loadConfig.bind(this));
        effects.windowAdded.connect(this.slotWindowAdded.bind(this));
        effects.windowClosed.connect(this.slotWindowClosed.bind(this));
        effects.windowDataChanged.connect(this.slotWindowDataChanged.bind(this));

        this.loadConfig();
    }

    loadConfig() {
        this.outDuration = animationTime(Math.min(80, effect.readConfig("OutDuration", 80) || 80));
    }

    slotWindowAdded(window) {
        // Leave popup opening instant so KWin BlurEffect paints inside rounded masks on frame 0
        // with zero unblurred-to-blurred transition delay.
        void window;
    }

    slotWindowClosed(window) {
        if (effects.hasActiveFullScreenEffect || !isPopupWindow(window) || !window.visible || window.skipsCloseAnimation) {
            return;
        }
        if (!effect.grab(window, Effect.WindowClosedGrabRole)) {
            return;
        }

        window.applePopupOut = animate({
            window: window,
            curve: QEasingCurve.OutCubic,
            duration: this.outDuration,
            type: Effect.Opacity,
            from: 1.0,
            to: 0.0
        });
    }

    slotWindowDataChanged(window, role) {
        if (role === Effect.WindowClosedGrabRole) {
            if (window.applePopupOut && effect.isGrabbed(window, role)) {
                cancel(window.applePopupOut);
                delete window.applePopupOut;
            }
        }
    }
}

new ApplePopupsEffect();
