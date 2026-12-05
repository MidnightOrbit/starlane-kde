#version 440
// Starlane — procedural deep-space backdrop.
// Nebula (domain-warped fbm), 3 parallax star layers, lit gas giant + moon,
// and a "starlane" highway with traffic flowing toward the planet.

layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;

layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float time;
    float nebulaIntensity;
    float starDensity;
    float planetEnabled;
    float laneEnabled;
    float panoOffset;
    float panoSpan;
    vec2 resolution;
    vec4 accentA;   // primary (scheme focus colour)
    vec4 accentB;   // secondary (scheme neutral colour)
    vec4 accentC;   // tertiary (scheme visited-link colour)
};

float hash12(vec2 p) {
    vec3 p3 = fract(vec3(p.xyx) * 0.1031);
    p3 += dot(p3, p3.yzx + 33.33);
    return fract((p3.x + p3.y) * p3.z);
}
vec2 hash22(vec2 p) {
    vec3 p3 = fract(vec3(p.xyx) * vec3(0.1031, 0.1030, 0.0973));
    p3 += dot(p3, p3.yzx + 33.33);
    return fract((p3.xx + p3.yz) * p3.zy);
}
float noise(vec2 p) {
    vec2 i = floor(p), f = fract(p);
    vec2 u = f * f * (3.0 - 2.0 * f);
    return mix(mix(hash12(i), hash12(i + vec2(1, 0)), u.x),
               mix(hash12(i + vec2(0, 1)), hash12(i + vec2(1, 1)), u.x), u.y);
}
const mat2 ROT = mat2(1.6, 1.2, -1.2, 1.6);
float fbm(vec2 p) {
    float v = 0.0, a = 0.5;
    for (int i = 0; i < 6; i++) { v += a * noise(p); p = ROT * p; a *= 0.5; }
    return v;
}
float fbm4(vec2 p) {
    float v = 0.0, a = 0.5;
    for (int i = 0; i < 4; i++) { v += a * noise(p); p = ROT * p; a *= 0.5; }
    return v;
}

// ---------------------------------------------------------------- stars
vec3 starLayer(vec2 p, float cells, float seed, float maxPx, float frac, float t) {
    vec2 g = p * cells;
    vec2 id = floor(g);
    vec2 f = fract(g) - 0.5;
    float h = hash12(id + seed);
    if (h < 1.0 - frac * starDensity) return vec3(0.0);
    vec2 off = (hash22(id + seed * 1.7) - 0.5) * 0.6;
    float pxToCell = cells / resolution.y;
    float rPx = mix(0.45, maxPx, pow(hash12(id + seed * 3.1), 6.0));
    float r = rPx * pxToCell;
    float d = length(f - off);
    float core = exp(-d * d / (r * r));
    float halo = 0.12 * r / (d + r * 0.6) * smoothstep(0.5, 0.15, d);
    float h2 = hash12(id + seed * 5.3);
    float tw = 0.72 + 0.28 * sin(t * (0.4 + 1.8 * h2) + h * 60.0);
    vec3 tint = mix(vec3(1.0, 0.82, 0.62), vec3(0.70, 0.84, 1.0), h2);
    tint = mix(tint, vec3(1.0), 0.4);
    return tint * (core + halo) * tw * (0.55 + 0.9 * pow(hash12(id + seed * 7.7), 2.0));
}

// ---------------------------------------------------------------- nebula
vec3 nebula(vec2 p, float t) {
    vec2 q = vec2(fbm(p * 1.1 + vec2(0.0, t * 0.004)),
                  fbm(p * 1.1 + vec2(5.2, 1.3) - t * 0.003));
    vec2 r = vec2(fbm4(p * 1.4 + 3.0 * q + vec2(1.7, 9.2) + t * 0.005),
                  fbm4(p * 1.4 + 3.0 * q + vec2(8.3, 2.8)));
    float f = fbm(p * 1.25 + 2.4 * r);

    // nebula sits in a soft diagonal band, like a galactic arm
    float band = exp(-pow((p.y - 0.50 - 0.28 * sin(p.x * 0.95)) * 2.0, 2.0));
    band = 0.12 + 0.88 * band;

    vec3 teal   = pow(accentA.rgb, vec3(1.6)) * 0.55;
    vec3 violet = pow(accentC.rgb, vec3(1.6)) * 0.58;
    vec3 amber  = pow(accentB.rgb, vec3(1.6)) * 0.95;
    vec3 deep   = mix(vec3(0.04, 0.07, 0.17), teal * 0.3, 0.35);

    vec3 col = mix(deep, teal, clamp(f * f * 2.2, 0.0, 1.0));
    col = mix(col, violet, smoothstep(0.45, 0.85, q.x) * smoothstep(0.3, 0.7, q.y) * 1.0);
    col = mix(col, amber, smoothstep(0.62, 0.85, f) * smoothstep(0.45, 0.8, r.y) * 0.8);

    float density = pow(smoothstep(0.40, 0.92, f), 1.6) * band * 1.6;
    // dark dust lanes
    float dust = smoothstep(0.52, 0.78, fbm4(p * 3.2 + r * 1.5 + 11.0));
    density *= 1.0 - 0.55 * dust;
    return col * density;
}

// ---------------------------------------------------------------- planet
const vec3 SUN = normalize(vec3(-0.80, 0.12, -0.58));

vec3 planetSurface(vec3 n, float t) {
    float lon = atan(n.x, n.z) + t * 0.0025;
    float lat = asin(clamp(n.y, -1.0, 1.0));
    vec2 sp = vec2(lon * 1.4, lat * 2.0);
    float warp = fbm4(sp * 2.0 + 3.0);
    float bands = fbm(vec2(sp.x * 0.5, lat * 10.0 + warp * 1.8));
    vec3 hi = mix(vec3(0.26, 0.40, 0.50), pow(accentA.rgb, vec3(1.6)) * 0.62, 0.45);
    vec3 c = mix(vec3(0.05, 0.09, 0.16), hi, smoothstep(0.25, 0.75, bands));
    c = mix(c, vec3(0.62, 0.48, 0.34), smoothstep(0.55, 0.78, fbm4(sp * 3.0 + 5.0)) * 0.45);
    // soft polar haze
    c = mix(c, vec3(0.55, 0.68, 0.78), smoothstep(0.75, 1.15, abs(lat)) * 0.4);
    return c;
}

vec4 planet(vec2 p, vec2 c, float rad, float t, out float mask) {
    vec2 d = (p - c) / rad;
    float r = length(d);
    float aa = 1.6 / (rad * resolution.y);
    mask = smoothstep(1.0, 1.0 - aa, r);

    vec2 lightDir2 = normalize(SUN.xy);
    float facing = dot(normalize(d), lightDir2);

    // atmosphere halo outside the limb
    float halo = exp(-max(r - 1.0, 0.0) * 24.0) * smoothstep(-0.5, 0.9, facing);
    vec3 atmoCol = mix(vec3(0.32, 0.66, 0.90), accentA.rgb * 1.05, 0.6);
    vec3 atmo = atmoCol * halo * 0.55 * step(1.0, r);

    vec3 col = vec3(0.0);
    if (r < 1.0) {
        float z = sqrt(1.0 - r * r);
        vec3 n = vec3(d, z);
        float diff = dot(n, SUN);
        float lit = smoothstep(-0.10, 0.55, diff);
        vec3 surf = planetSurface(n, t);
        col = surf * (0.008 + 1.0 * lit);
        // night-side station lights (X4 vibes)
        vec2 lg = vec2(atan(n.x, n.z) + t * 0.0025, asin(n.y)) * vec2(160.0, 160.0);
        vec2 lf = fract(lg) - 0.5;
        float lights = step(0.975, hash12(floor(lg))) * exp(-dot(lf, lf) * 40.0);
        col += vec3(1.0, 0.7, 0.4) * lights * 1.1 * smoothstep(0.0, -0.3, diff) * z;
        // rim scattering
        float rim = pow(1.0 - z, 2.5);
        col += atmoCol * 0.95 * rim * smoothstep(-0.45, 0.5, diff) * 1.3;
        // subtle specular
        vec3 h = normalize(SUN + vec3(0, 0, 1));
        col += vec3(0.9, 0.85, 0.75) * pow(max(dot(n, h), 0.0), 40.0) * 0.08;
    }
    return vec4(col + atmo, halo);
}

// ---------------------------------------------------------------- starlane
float laneY(float x) { return 0.80 - 0.36 * x + 0.06 * sin(x * 2.3 + 0.4); }

vec3 starlane(vec2 p, float t) {
    float y0 = laneY(p.x);
    float slope = (laneY(p.x + 0.001) - y0) / 0.001;
    float dist = (p.y - y0) / sqrt(1.0 + slope * slope);
    float fadeEnds = smoothstep(-0.05, 0.25, p.x);
    vec3 col = vec3(0.0);

    // faint guide glow of the lane
    vec3 guide = accentA.rgb * 0.8;
    col += guide * exp(-dist * dist / 0.00012) * 0.10;
    col += guide * exp(-dist * dist / 0.0000045) * 0.10;

    float px = 1.0 / resolution.y;
    float s = p.x * sqrt(1.0 + slope * slope);
    // two traffic directions, slightly offset either side of the lane centre
    for (int k = 0; k < 2; k++) {
        float dir = k == 0 ? 1.0 : -1.0;
        float offs = dir * 2.2 * px;
        float w = 1.1 * px;
        float across = exp(-pow(dist - offs, 2.0) / (w * w));
        float kk = s * 7.0 - dir * t * 0.55 + float(k) * 13.0;
        float cell = floor(kk);
        float fr = fract(kk);
        if (dir < 0.0) fr = 1.0 - fr;
        float exists = step(0.45, hash12(vec2(cell, float(k) * 7.0)));
        float head = 0.85;
        float streak = fr < head ? pow(fr / head, 9.0) : exp(-(fr - head) * 140.0);
        vec3 tint = k == 0 ? mix(accentB.rgb, vec3(1.0), 0.25) : mix(accentA.rgb, vec3(1.0), 0.35);
        col += tint * across * streak * exists * 0.9;
    }
    return col * fadeEnds * laneEnabled;
}

void main() {
    vec2 frag = vec2(qt_TexCoord0.x, 1.0 - qt_TexCoord0.y) * resolution;
    float aspect = resolution.x / resolution.y;
    vec2 p = frag / resolution.y;              // y: 0 bottom .. 1 top
    p.x += panoOffset * aspect;                // multi-monitor panorama
    float t = time;

    // ---- background gradient
    vec3 col = mix(vec3(0.010, 0.014, 0.030), vec3(0.020, 0.030, 0.060), p.y);

    // ---- gentle camera sway (bounded, so the composition never drifts away)
    vec2 sway = vec2(sin(t * 0.031) + 0.5 * sin(t * 0.013 + 1.7),
                     0.6 * sin(t * 0.023 + 0.4)) * 0.035;
    // nebula "breathes" around the tuned look instead of evolving forever
    float tn = 650.0 + 70.0 * sin(t * 0.009) + 30.0 * sin(t * 0.021 + 2.0);

    // ---- nebula
    vec2 np = p * 1.15 + sway * 0.45 + vec2(0.975, 0.0);
    col += nebula(np, tn) * 0.85 * nebulaIntensity;

    // ---- stars, three parallax depths (near layers sway more)
    col += starLayer(p + sway * 0.25, 45.0, 1.0, 2.2, 0.30, t) * 1.0;
    col += starLayer(p + sway * 0.55, 110.0, 17.0, 1.3, 0.16, t) * 0.70;
    col += starLayer(p + sway * 1.00, 230.0, 43.0, 0.8, 0.08, t) * 0.45;

    // ---- distant sun glow off the top-left
    vec2 sunPos = vec2(-0.15, 1.15);
    float sd = length(p - sunPos);
    col += vec3(1.0, 0.78, 0.52) * 0.10 / (sd * sd * 4.0 + 0.6) * 1.2;
    col += vec3(1.0, 0.80, 0.60) * exp(-abs(p.y - sunPos.y + 0.07 * (p.x - sunPos.x)) * 140.0) * exp(-sd * 2.6) * 0.06;

    // ---- starlane highway
    col += starlane(p, mod(t, 1200.0));

    // ---- gas giant (lower right) + small moon
    if (planetEnabled > 0.5) {
        float m;
        vec4 pl = planet(p, vec2(aspect * 0.97, -0.62), 0.98, t, m);
        col = mix(col, pl.rgb, m);
        col += pl.rgb * (1.0 - m);

        float mm;
        vec2 moonC = vec2(aspect * 0.585, 0.17);
        vec4 mo = planet(p, moonC, 0.022, t * 3.0 + 40.0, mm);
        vec3 moonCol = mo.rgb * vec3(1.15, 1.05, 0.95);
        col = mix(col, moonCol, mm * (1.0 - m));

        // distant amber world (sits on the second screen of a panorama)
        float dm;
        vec2 farC = vec2(aspect * 1.72, 0.66);
        vec4 far = planet(p, farC, 0.075, t * 0.6 + 120.0, dm);
        vec3 farCol = far.rgb * vec3(2.1, 1.25, 0.6);
        col = mix(col, farCol, dm);
        col += farCol * 0.25 * (1.0 - dm);
    }

    // ---- vignette, gentle tone-map, dither (prevents gradient banding)
    vec2 uv = vec2((qt_TexCoord0.x + panoOffset) / max(panoSpan, 1.0), qt_TexCoord0.y) - 0.5;
    col *= 1.0 - 0.38 * dot(uv * vec2(0.9, 1.1), uv * vec2(0.9, 1.1)) * 2.0;
    col = vec3(1.0) - exp(-col * 1.35);
    col = pow(col, vec3(0.95));
    col += (hash12(frag + fract(t) * 91.0) - 0.5) / 255.0;

    fragColor = vec4(col, 1.0) * qt_Opacity;
}
