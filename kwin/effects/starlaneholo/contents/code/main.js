/*
    Starlane Holo — menus, dropdowns and tooltips project open from the top
    down like a hologram, with a glowing leading edge.
    SPDX-License-Identifier: GPL-2.0-or-later
*/

"use strict";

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

class StarlaneHoloEffect {
    constructor() {
        this.shader = starlaneShader(2);
        effect.configChanged.connect(this.loadConfig.bind(this));
        effects.windowAdded.connect(this.slotAdded.bind(this));
        effects.windowClosed.connect(this.slotClosed.bind(this));
        this.loadConfig();
    }

    loadConfig() {
        this.inDuration = starlaneTime(190);
        this.outDuration = starlaneTime(120);
        if (this.shader) {
            effect.setUniform(this.shader, "sl_flip", Number(effect.readConfig("Flip", 0)));
            effect.setUniform(this.shader, "sl_accent", starlaneAccent());
        }
    }

    static isHoloWindow(window) {
        if (window.lockScreen || window.outline || window.deleted && !window.visible) {
            return false;
        }
        const plasma = window.windowClass == "plasmashell plasmashell"
                    || window.windowClass == "plasmashell org.kde.plasmashell";
        // Plasma's panel popups already slide out of the panel; keep its tooltips though
        if (plasma) {
            return window.tooltip;
        }
        return window.popupMenu || window.dropdownMenu || window.tooltip || window.comboBox
            || (window.popupWindow && !window.hasDecoration);
    }

    slotAdded(window) {
        if (effects.hasActiveFullScreenEffect || !window.visible || !StarlaneHoloEffect.isHoloWindow(window)) {
            return;
        }
        const anims = [
            { type: Effect.Scale, from: { value1: 1.0, value2: 0.94 }, curve: QEasingCurve.OutCubic },
            { type: Effect.Opacity, from: 0.0, to: 1.0, curve: QEasingCurve.OutQuad },
        ];
        if (this.shader) {
            anims.push({ type: Effect.ShaderUniform, uniform: "sl_progress", from: 0.0, to: 1.0,
                         curve: QEasingCurve.OutQuad });
        }
        window.holoInAnimation = animate({
            window: window,
            duration: this.inDuration,
            fragmentShader: this.shader || undefined,
            animations: anims,
        });
    }

    slotClosed(window) {
        if (effects.hasActiveFullScreenEffect || !window.visible || window.skipsCloseAnimation
                || !StarlaneHoloEffect.isHoloWindow(window)) {
            return;
        }
        if (window.holoInAnimation) {
            cancel(window.holoInAnimation);
            delete window.holoInAnimation;
        }
        // a quick fade with the scanlines coming back; no wipe, so closing feels instant
        window.holoOutAnimation = animate({
            window: window,
            duration: this.outDuration,
            animations: [
                { type: Effect.Opacity, to: 0.0, curve: QEasingCurve.InQuad },
                { type: Effect.Scale, to: { value1: 1.0, value2: 0.97 }, curve: QEasingCurve.InQuad },
            ],
        });
    }
}

new StarlaneHoloEffect();
