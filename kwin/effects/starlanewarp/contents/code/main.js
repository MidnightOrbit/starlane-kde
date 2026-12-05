/*
    Starlane Warp — windows drop out of hyperspace when they open
    and jump away when they close.

    Based on KWin's scale effect:
    SPDX-FileCopyrightText: 2018, 2021 Vlad Zahorodnii <vlad.zahorodnii@kde.org>
    SPDX-License-Identifier: GPL-2.0-or-later
*/

"use strict";

const blacklist = {
    // The logout screen has to be animated only by the logout effect.
    "ksmserver ksmserver": [],
    "ksmserver-logout-greeter ksmserver-logout-greeter": [],
    // KDE Plasma splash screen has to be animated only by the login effect.
    "ksplashqml ksplashqml": [],
    "spectacle org.kde.spectacle": ["region-editor"],
};

// ---- shared Starlane helpers (same in every Starlane effect)
function starlaneAccent() {
    const hex = String(effect.readConfig("Accent", "#a47cff")).replace("#", "");
    const v = parseInt(hex.length === 6 ? hex : "a47cff", 16);
    return [((v >> 16) & 255) / 255, ((v >> 8) & 255) / 255, (v & 255) / 255];
}
function starlaneShader(mode) {
    const traits = Effect.MapTexture | Effect.Modulate;
    let id = effect.addFragmentShader(traits, "starlane_es.frag");
    if (!id) id = effect.addFragmentShader(traits, "starlane_core.frag");
    if (id) {
        effect.setUniform(id, "sl_mode", mode);
        effect.setUniform(id, "sl_flip", Number(effect.readConfig("Flip", 0)));
        effect.setUniform(id, "sl_accent", starlaneAccent());
    }
    return id;
}
function starlaneTime(ms) {
    return animationTime(ms) * Number(effect.readConfig("SlowMotion", 1));
}
// ----

class StarlaneWarpEffect {
    constructor() {
        this.shader = starlaneShader(0);
        effect.configChanged.connect(this.loadConfig.bind(this));
        effect.animationEnded.connect(this.cleanupForcedRoles.bind(this));
        effects.windowAdded.connect(this.slotWindowAdded.bind(this));
        effects.windowClosed.connect(this.slotWindowClosed.bind(this));
        effects.windowDataChanged.connect(this.slotWindowDataChanged.bind(this));
        this.loadConfig();
    }

    loadConfig() {
        this.inDuration = starlaneTime(430);
        this.outDuration = starlaneTime(300);
        if (this.shader) {
            effect.setUniform(this.shader, "sl_flip", Number(effect.readConfig("Flip", 0)));
            effect.setUniform(this.shader, "sl_accent", starlaneAccent());
        }
    }

    static isWarpWindow(window) {
        // Most plasmashell windows are panels/popups; only animate its decorated dialogs.
        if (window.windowClass == "plasmashell plasmashell"
                || window.windowClass == "plasmashell org.kde.plasmashell") {
            return window.hasDecoration;
        }
        const blacklistedTags = blacklist[window.windowClass];
        if (blacklistedTags && (blacklistedTags.length === 0 || blacklistedTags.includes(window.tag))) {
            return false;
        }
        if (window.hasDecoration) {
            return true;
        }
        // menus, tooltips etc. belong to Starlane Holo
        if (window.popupWindow) {
            return false;
        }
        if (window.lockScreen || window.outline) {
            return false;
        }
        if (!window.managed) {
            return false;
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

    slotWindowAdded(window) {
        if (effects.hasActiveFullScreenEffect || !StarlaneWarpEffect.isWarpWindow(window)
                || !window.visible || effect.isGrabbed(window, Effect.WindowAddedGrabRole)) {
            return;
        }
        this.setupForcedRoles(window);
        const anims = [
            // a long thin streak that snaps into the window's shape
            { type: Effect.Scale, from: { value1: 1.30, value2: 0.035 }, curve: QEasingCurve.OutExpo },
            { type: Effect.Opacity, from: 0.0, to: 1.0, curve: QEasingCurve.OutQuad,
              duration: Math.max(1, this.inDuration * 0.3) },
        ];
        if (this.shader) {
            anims.push({ type: Effect.ShaderUniform, uniform: "sl_progress", from: 0.0, to: 1.0,
                         curve: QEasingCurve.OutCubic });
        }
        window.warpInAnimation = animate({
            window: window,
            duration: this.inDuration,
            fragmentShader: this.shader || undefined,
            animations: anims,
        });
    }

    slotWindowClosed(window) {
        if (effects.hasActiveFullScreenEffect || !StarlaneWarpEffect.isWarpWindow(window)
                || !window.visible || window.skipsCloseAnimation
                || effect.isGrabbed(window, Effect.WindowClosedGrabRole)) {
            return;
        }
        if (window.warpInAnimation) {
            cancel(window.warpInAnimation);
            delete window.warpInAnimation;
        }
        this.setupForcedRoles(window);
        const anims = [
            // squeeze into a streak and jump away
            { type: Effect.Scale, to: { value1: 1.32, value2: 0.03 }, curve: QEasingCurve.InExpo },
            { type: Effect.Opacity, to: 0.0, curve: QEasingCurve.InQuint },
        ];
        if (this.shader) {
            anims.push({ type: Effect.ShaderUniform, uniform: "sl_progress", from: 1.0, to: 0.0,
                         curve: QEasingCurve.InQuad });
        }
        window.warpOutAnimation = animate({
            window: window,
            duration: this.outDuration,
            fragmentShader: this.shader || undefined,
            animations: anims,
        });
    }

    slotWindowDataChanged(window, role) {
        if (role == Effect.WindowAddedGrabRole) {
            if (window.warpInAnimation && effect.isGrabbed(window, role)) {
                cancel(window.warpInAnimation);
                delete window.warpInAnimation;
                this.cleanupForcedRoles(window);
            }
        } else if (role == Effect.WindowClosedGrabRole) {
            if (window.warpOutAnimation && effect.isGrabbed(window, role)) {
                cancel(window.warpOutAnimation);
                delete window.warpOutAnimation;
                this.cleanupForcedRoles(window);
            }
        }
    }
}

new StarlaneWarpEffect();
