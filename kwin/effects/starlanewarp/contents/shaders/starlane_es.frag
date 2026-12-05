#version 300 es
precision highp float;
precision highp int;

// Starlane window-animation shader, shared by the Starlane KWin effects.
// build/gen_effect_shaders.py adds the #version header (GLES 3 and desktop GL 1.40
// variants) and copies the result into each effect package.
//
// The window (with decoration and shadow) arrives as one premultiplied texture.
// Everything is measured relative to the window or in texture pixels, which
// already include the display scale, so it looks the same at 1080p, 1440p, 4K.
//
//   sl_mode 0  Hyperspace Arrival / Jump Out   (open / close)
//   sl_mode 1  Dock Beam                       (minimize / restore)
//   sl_mode 2  Holo Unfold                     (menus, tooltips, popups)
//   sl_progress: 0 = fully "in effect", 1 = the plain window

uniform sampler2D sampler;
uniform vec4 modulation;

uniform float sl_progress;
uniform float sl_mode;
uniform vec3 sl_accent;
uniform float sl_flip;      // 1.0 if the offscreen texture is stored bottom-up

in vec2 texcoord0;
out vec4 fragColor;

float hash(float x) { return fract(sin(x * 12.9898 + 78.233) * 43758.5453); }
float luma(vec3 c) { return dot(c, vec3(0.299, 0.587, 0.114)); }

vec4 hyperspace(vec2 uv, float y, float p, vec2 texSize) {
    float e = 1.0 - p;
    vec3 hot = mix(sl_accent, vec3(1.0), 0.35);

    // horizontal motion streak
    float spread = e * e * 0.24;
    vec4 c = vec4(0.0);
    float ws = 0.0;
    for (int i = -6; i <= 6; i++) {
        float f = float(i) / 6.0;
        float w = 1.0 - 0.75 * abs(f);
        c += texture(sampler, uv + vec2(f * spread, 0.0)) * w;
        ws += w;
    }
    c /= ws;

    // chromatic fringe along the travel direction
    float ca = e * 0.016;
    float fr = min(1.0, e * 1.6);
    c.r = mix(c.r, texture(sampler, uv + vec2(ca, 0.0)).r, fr);
    c.b = mix(c.b, texture(sampler, uv - vec2(ca, 0.0)).b, fr);

    // content glows in the accent colour while it is "in transit"
    c.rgb = mix(c.rgb, hot * max(luma(c.rgb), c.a * 0.4) * 1.5, e * 0.7);

    // fine scanlines (about every 4 texture pixels) fading out as it settles
    float lines = 0.5 + 0.5 * sin(y * texSize.y * 1.57);
    c.rgb *= 1.0 - e * 0.35 * lines;

    // bright core line through the middle: additive, so it also lights the shadow area
    float core = exp(-abs(y - 0.5) * (14.0 + 140.0 * p)) * e * e;
    c.rgb += hot * core * 1.3;
    c.a += core * 0.25;

    // a single scan line sweeps down as the window locks in
    float sp = smoothstep(0.3, 1.0, p);
    float sweep = exp(-abs(y - sp) * 80.0) * (1.0 - smoothstep(0.82, 1.0, p)) * step(0.3, p);
    c.rgb += sl_accent * sweep * c.a * 0.9;
    return c;
}

vec4 dockBeam(vec2 uv, float y, float p, vec2 texSize) {
    // the window splits into horizontal strips (~7 texture pixels each)
    float bands = max(12.0, texSize.y / 7.0);
    float row = floor(y * bands);
    float r = hash(row);
    // strips leave in a random order, biased so the top goes first
    float thr = 0.12 + 0.62 * r + 0.24 * (1.0 - y);
    float vis = smoothstep(thr - 0.12, thr + 0.02, p);
    float shift = (1.0 - vis) * (hash(row + 17.0) - 0.5) * 0.22;
    vec4 c = texture(sampler, uv + vec2(shift, 0.0));
    float a0 = c.a;

    float e = 1.0 - p;
    c.rgb = mix(c.rgb, sl_accent * max(luma(c.rgb), 0.3) * 1.4, e * 0.6);
    // thin dark gap between strips
    float gap = smoothstep(0.78, 0.92, fract(y * bands));
    c *= 1.0 - gap * min(1.0, e * 2.0) * 0.8;

    // strips flare in the accent colour as they beam out
    float flare = vis * (1.0 - vis) * 4.0;
    vec4 outc = c * vis;
    outc.rgb += mix(sl_accent, vec3(1.0), 0.3) * flare * a0 * 1.2;
    outc.a += flare * a0 * 0.5;
    return outc;
}

vec4 holo(vec2 uv, float y, float p, vec2 texSize) {
    vec4 c = texture(sampler, uv);
    float e = 1.0 - p;
    // reveal from the top down, with a glowing leading edge
    float edge = p * 1.12;
    float vis = 1.0 - smoothstep(edge - 0.08, edge, y);
    float glow = exp(-abs(y - edge) * 45.0) * e;
    float lines = 0.5 + 0.5 * sin(y * texSize.y * 1.57);
    c.rgb *= 1.0 - e * 0.4 * lines;
    c.rgb = mix(c.rgb, sl_accent * max(luma(c.rgb), c.a * 0.3) * 1.4, e * 0.35);
    vec4 outc = c * vis;
    outc.rgb += mix(sl_accent, vec3(1.0), 0.4) * glow * c.a * 1.4;
    outc.a = max(outc.a, glow * c.a * 0.6);
    return outc;
}

void main() {
    vec2 uv = texcoord0;
    float y = sl_flip > 0.5 ? 1.0 - uv.y : uv.y;   // y: 0 = top of the window
    vec2 texSize = vec2(textureSize(sampler, 0));
    float p = clamp(sl_progress, 0.0, 1.0);

    vec4 c;
    if (p >= 0.999) {
        c = texture(sampler, uv);
    } else if (sl_mode < 0.5) {
        c = hyperspace(uv, y, p, texSize);
    } else if (sl_mode < 1.5) {
        c = dockBeam(uv, y, p, texSize);
    } else {
        c = holo(uv, y, p, texSize);
    }
    fragColor = c * modulation;
}
