/*
    Starlane Dock Beam — minimized windows break into glowing scanlines and
    beam down into their dock icon; restoring beams them back up.

    Based on KWin's squash effect:
    SPDX-FileCopyrightText: 2018 Vlad Zahorodnii <vlad.zahorodnii@kde.org>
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

class StarlaneDockEffect {
    constructor() {
        this.shader = starlaneShader(1);
        effect.configChanged.connect(this.loadConfig.bind(this));
        effect.animationEnded.connect(w => w.setData(Effect.WindowForceBlurRole, null));
        // KWin 6: minimize state is a per-window signal
        const watch = (window) => {
            window.minimizedChanged.connect(() => {
                if (window.minimized) {
                    this.slotMinimized(window);
                } else {
                    this.slotUnminimized(window);
                }
            });
        };
        effects.windowAdded.connect(watch);
        effects.stackingOrder.forEach(watch);
        this.loadConfig();
    }

    loadConfig() {
        this.duration = starlaneTime(420);
        if (this.shader) {
            effect.setUniform(this.shader, "sl_flip", Number(effect.readConfig("Flip", 0)));
            effect.setUniform(this.shader, "sl_accent", starlaneAccent());
        }
    }

    // where the window goes: its task-manager icon, or the bottom middle of its screen
    static target(window) {
        const icon = window.iconGeometry;
        if (icon.width > 0 && icon.height > 0) {
            return icon;
        }
        try {
            const area = effects.clientArea(KWin.ScreenArea, window);
            return { x: area.x + area.width / 2 - 24, y: area.y + area.height - 48, width: 48, height: 48 };
        } catch (e) {
            const g = window.geometry;
            return { x: g.x + g.width / 2 - 24, y: g.y + g.height + 120, width: 48, height: 48 };
        }
    }

    anims(window, minimizing) {
        const w = window.geometry;
        const t = StarlaneDockEffect.target(window);
        const away = {
            value1: t.x - w.x - (w.width - t.width) / 2,
            value2: t.y - w.y - (w.height - t.height) / 2,
        };
        const small = { value1: t.width, value2: t.height };
        const full = { value1: w.width, value2: w.height };
        const zero = { value1: 0.0, value2: 0.0 };
        const list = [
            minimizing
                ? { type: Effect.Size, from: full, to: small, curve: QEasingCurve.InOutCubic }
                : { type: Effect.Size, from: small, to: full, curve: QEasingCurve.OutQuart },
            minimizing
                ? { type: Effect.Translation, from: zero, to: away, curve: QEasingCurve.InCubic }
                : { type: Effect.Translation, from: away, to: zero, curve: QEasingCurve.OutQuart },
            minimizing
                ? { type: Effect.Opacity, from: 1.0, to: 0.0, curve: QEasingCurve.InExpo }
                : { type: Effect.Opacity, from: 0.0, to: 1.0, curve: QEasingCurve.OutQuad,
                    duration: Math.max(1, this.duration * 0.35) },
        ];
        if (this.shader) {
            list.push(minimizing
                ? { type: Effect.ShaderUniform, uniform: "sl_progress", from: 1.0, to: 0.0, curve: QEasingCurve.Linear }
                : { type: Effect.ShaderUniform, uniform: "sl_progress", from: 0.0, to: 1.0, curve: QEasingCurve.InQuad });
        }
        return list;
    }

    slotMinimized(window) {
        if (effects.hasActiveFullScreenEffect) {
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
        window.setData(Effect.WindowForceBlurRole, true);
        window.minimizeAnimation = animate({
            window: window,
            duration: this.duration,
            keepAlive: false,
            fragmentShader: this.shader || undefined,
            animations: this.anims(window, true),
        });
    }

    slotUnminimized(window) {
        if (effects.hasActiveFullScreenEffect) {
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
        window.setData(Effect.WindowForceBlurRole, true);
        window.unminimizeAnimation = animate({
            window: window,
            duration: this.duration,
            keepAlive: false,
            fragmentShader: this.shader || undefined,
            animations: this.anims(window, false),
        });
    }
}

new StarlaneDockEffect();
