#version 440

// The sky at the top of the Weather popup (components/popup/weather/WeatherSky.qml):
// a gradient, the light of the sun or the moon, one layer that moves (rays, stars,
// clouds, fog, rain or snow), a shade behind the text and a soft end into the
// popup's surface. After a change run scripts/build-shaders.sh, which writes
// weather-sky.frag.qsb: that is what ships.
//
// The positions are those of the design, which is drawn at twice the size of the
// popup and 720 units wide. They count from the right edge, where the light is,
// so a wider popup shows more sky on the left.

layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;

layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    // Which sky, see WeatherSky.js: 0 clear, 1 night, 2 partly, 3 cloudy, 4 fog,
    // 5 rain, 6 storm, 7 snow.
    float scene;
    // How far the moving layer has come (0 to 1) and how bright the lightning is.
    float progress;
    float flash;
    // How bright clouds, fog and snow are: less at night.
    float light;
    // The popup's upper corners: how far they reach, and their exponent.
    float reach;
    float power;
    // The size of the sky in pixels.
    vec2 frame;
    vec4 high;
    vec4 middle;
    vec4 low;
    vec4 veil;
    vec4 surface;
};

// One device pixel, in design units.
float px;

// `above` on top of `under`; both hold colours that are already multiplied by alpha.
vec4 over(vec4 above, vec4 under) {
    return above + under * (1.0 - above.a);
}

vec4 tint(vec3 color, float alpha) {
    return vec4(color * alpha, alpha);
}

vec2 turned(vec2 p, float degrees_) {
    float a = radians(degrees_);
    return vec2(cos(a) * p.x + sin(a) * p.y, cos(a) * p.y - sin(a) * p.x);
}

// From a to b as t goes from x0 to x1.
float ramp(float x0, float x1, float t) {
    return clamp((t - x0) / (x1 - x0), 0.0, 1.0);
}

// A soft white ellipse: `strong` in the middle, `half_` at `bend` of its size.
vec4 puff(vec2 p, vec2 centre, vec2 size, vec3 color, float strong, float half_, float bend) {
    float r = length((p - centre) / size);
    float a = r < bend ? mix(strong, half_, r / bend) : mix(half_, 0.0, ramp(bend, 1.0, r));
    return tint(color, a * light);
}

float dot_(vec2 p, vec2 centre, float radius, float alpha) {
    return alpha * (1.0 - ramp(radius, radius + max(1.35, px), length(p - centre)));
}

// A line of rain, fading in from the top. The pattern repeats every 208 units.
float streak(vec2 p, float x, float from, float to, float alpha) {
    float side = clamp((1.0 + px * 0.5 - abs(p.x - x - 1.0)) / px, 0.0, min(1.0, 2.0 / px));
    float end = clamp((to - p.y) / px + 0.5, 0.0, 1.0);
    return alpha * side * ramp(from, to, p.y) * end;
}

vec4 sun(vec2 p, vec2 centre, float size, float wide) {
    float r = length(p - centre) / size;
    vec4 core = tint(vec3(1.0, 0.992, 0.957), 1.0);
    vec4 glow = tint(vec3(1.0, 0.949, 0.822), 0.88 - 0.04 * wide);
    vec4 haze = tint(vec3(1.0, 0.952, 0.887), 0.5 - 0.06 * wide);
    vec4 far = tint(vec3(0.914, 0.957, 0.969), 0.24 - 0.04 * wide);

    if (r < 0.17 + 0.01 * wide)
        return mix(core, glow, ramp(0.09, 0.17 + 0.01 * wide, r));
    if (r < 0.32 + 0.02 * wide)
        return mix(glow, haze, ramp(0.17 + 0.01 * wide, 0.32 + 0.02 * wide, r));
    if (r < 0.55 + 0.03 * wide)
        return mix(haze, far, ramp(0.32 + 0.02 * wide, 0.55 + 0.03 * wide, r));
    return mix(far, vec4(0.0), ramp(0.55 + 0.03 * wide, 1.0, r));
}

// One ray of the sun: from `a` over its middle `b` to `c`, in turns.
float ray(float turn, float a, float b, float c, float alpha) {
    return alpha * min(ramp(a, b, turn), 1.0 - ramp(b, c, turn));
}

vec4 rays(vec2 p, vec2 centre) {
    vec2 q = p - centre;
    float r = length(q) / 550.0;
    float turn = fract((degrees(atan(q.x, -q.y)) - 12.0 - 26.0 * progress) / 360.0 + 2.0);
    float a = ray(turn, 0.03, 0.08, 0.14, 0.46) + ray(turn, 0.21, 0.25, 0.30, 0.28)
        + ray(turn, 0.37, 0.43, 0.50, 0.48) + ray(turn, 0.56, 0.61, 0.66, 0.30)
        + ray(turn, 0.72, 0.78, 0.85, 0.46) + ray(turn, 0.90, 0.94, 0.98, 0.26);
    float reach_ = r < 0.11 ? ramp(0.03, 0.11, r)
        : r < 0.36 ? mix(1.0, 0.5, ramp(0.11, 0.36, r)) : 0.5 * (1.0 - ramp(0.36, 0.76, r));
    return tint(vec3(1.0, 0.980, 0.922), a * reach_);
}

vec4 moon(vec2 p) {
    float r = length(p - vec2(578.0, 146.0));
    vec4 disc = tint(mix(vec3(0.976, 0.988, 1.0), vec3(0.808, 0.882, 0.945), ramp(0.0, 37.0, r)), 1.0);
    vec4 rim = tint(vec3(0.761, 0.859, 0.945), 0.3);
    vec4 halo = tint(vec3(0.651, 0.757, 0.867), 0.12);

    if (r < 38.0 + px)
        return mix(disc, rim, ramp(38.0 - px * 0.5, 38.0 + px * 0.5, r));
    return r < 130.0 ? mix(rim, halo, ramp(38.0, 130.0, r)) : halo * (1.0 - ramp(130.0, 280.0, r));
}

// They turn by 6 degrees around a point above the popup.
vec4 stars(vec2 p) {
    vec2 centre = vec2(679.0, -212.0);
    p = centre + turned(p - centre, 6.0 * (1.0 - progress)) + vec2(60.0);
    float s = 0.0;

    s = max(s, dot_(p, vec2(327.6, 279.4), 1.2, 0.4)); s = max(s, dot_(p, vec2(386.4, 172.72), 1.4, 0.7));
    s = max(s, dot_(p, vec2(420.0, 396.24), 1.1, 0.45)); s = max(s, dot_(p, vec2(436.8, 294.64), 2.0, 0.95));
    s = max(s, dot_(p, vec2(478.8, 142.24), 1.2, 0.55)); s = max(s, dot_(p, vec2(504.0, 233.68), 1.6, 0.8));
    s = max(s, dot_(p, vec2(537.6, 355.6), 1.3, 0.6)); s = max(s, dot_(p, vec2(554.4, 152.4), 1.9, 0.9));
    s = max(s, dot_(p, vec2(588.0, 304.8), 1.1, 0.5)); s = max(s, dot_(p, vec2(613.2, 386.08), 1.8, 0.9));
    s = max(s, dot_(p, vec2(630.0, 132.08), 1.1, 0.5)); s = max(s, dot_(p, vec2(672.0, 335.28), 1.2, 0.5));
    s = max(s, dot_(p, vec2(705.6, 406.4), 1.3, 0.5)); s = max(s, dot_(p, vec2(739.2, 314.96), 1.5, 0.7));
    s = max(s, dot_(p, vec2(772.8, 172.72), 1.7, 0.85)); s = max(s, dot_(p, vec2(798.0, 365.76), 1.4, 0.6));
    s = max(s, dot_(p, vec2(823.2, 233.68), 1.2, 0.5));

    return tint(vec3(1.0), s);
}

vec4 partly(vec2 p) {
    p = vec2((p.x - 90.0 * (1.0 - progress) - 400.0) / 1.35 + 400.0, (p.y - 96.0) / 1.35);
    vec3 white = vec3(0.976, 0.988, 1.0);
    vec3 pale = vec3(0.953, 0.980, 1.0);

    vec4 c = puff(p, vec2(320.0, 180.0), vec2(170.0, 20.0), pale, 0.4, 0.2, 0.5);
    c = over(puff(p, vec2(470.0, 140.0), vec2(210.0, 34.0), pale, 0.75, 0.35, 0.52), c);
    c = over(puff(p, vec2(392.0, 92.0), vec2(96.0, 44.0), white, 0.85, 0.42, 0.5), c);
    return over(puff(p, vec2(330.0, 118.0), vec2(150.0, 46.0), white, 0.92, 0.5, 0.5), c);
}

vec4 cloudy(vec2 p) {
    p = vec2((p.x - 90.0 * (1.0 - progress) - 430.0) / 1.3 + 400.0, (p.y - 14.0) / 1.6);

    vec4 c = puff(p, vec2(630.0, 164.0), vec2(200.0, 46.0), vec3(0.949, 0.965, 0.976), 0.6, 0.3, 0.5);
    c = over(puff(p, vec2(400.0, 142.0), vec2(260.0, 44.0), vec3(0.898, 0.925, 0.945), 0.6, 0.28, 0.52), c);
    c = over(puff(p, vec2(490.0, 92.0), vec2(180.0, 60.0), vec3(0.918, 0.937, 0.953), 0.8, 0.38, 0.5), c);
    return over(puff(p, vec2(320.0, 60.0), vec2(240.0, 62.0), vec3(0.847, 0.875, 0.902), 0.7, 0.34, 0.52), c);
}

vec4 fog(vec2 p) {
    p = vec2(p.x - 90.0 * (1.0 - progress) + 100.0, p.y / 1.6);

    vec4 c = puff(p, vec2(180.0, 186.0), vec2(300.0, 18.0), vec3(1.0), 0.7, 0.35, 0.5);
    c = over(puff(p, vec2(640.0, 156.0), vec2(460.0, 34.0), vec3(1.0), 0.95, 0.45, 0.55), c);
    c = over(puff(p, vec2(420.0, 112.0), vec2(360.0, 22.0), vec3(1.0), 0.75, 0.3, 0.55), c);
    return over(puff(p, vec2(560.0, 66.0), vec2(420.0, 26.0), vec3(1.0), 0.85, 0.4, 0.55), c);
}

// Falls by four of its own heights, slanted by 14 degrees.
vec4 rain(vec2 p) {
    p = turned(p - vec2(486.0, 190.0), 14.0) + vec2(310.0, 1170.0 - 832.0 * progress);
    p.y = mod(p.y, 208.0);
    float s = 0.0;

    s += streak(p, 24.0, 24.96, 47.84, 0.04); s += streak(p, 52.0, 120.64, 158.08, 0.11);
    s += streak(p, 78.0, 62.4, 81.12, 0.08); s += streak(p, 100.0, 166.4, 191.36, 0.1);
    s += streak(p, 124.0, 8.32, 43.68, 0.24); s += streak(p, 148.0, 95.68, 114.4, 0.16);
    s += streak(p, 168.0, 137.28, 158.08, 0.19); s += streak(p, 190.0, 41.6, 74.88, 0.41);
    s += streak(p, 210.0, 178.88, 201.76, 0.25); s += streak(p, 232.0, 79.04, 104.0, 0.28);
    s += streak(p, 252.0, 16.64, 52.0, 0.56); s += streak(p, 270.0, 128.96, 153.92, 0.32);
    s += streak(p, 292.0, 58.24, 76.96, 0.34); s += streak(p, 312.0, 158.08, 193.44, 0.65);
    s += streak(p, 330.0, 99.84, 118.56, 0.36); s += streak(p, 352.0, 29.12, 49.92, 0.36);
    s += streak(p, 370.0, 174.72, 208.0, 0.66); s += streak(p, 392.0, 74.88, 97.76, 0.36);
    s += streak(p, 410.0, 141.44, 162.24, 0.36); s += streak(p, 430.0, 4.16, 43.68, 0.66);
    s += streak(p, 452.0, 112.32, 133.12, 0.36); s += streak(p, 470.0, 49.92, 68.64, 0.36);
    s += streak(p, 492.0, 162.24, 197.6, 0.66); s += streak(p, 510.0, 91.52, 116.48, 0.36);
    s += streak(p, 530.0, 20.8, 41.6, 0.36); s += streak(p, 550.0, 133.12, 168.48, 0.66);
    s += streak(p, 568.0, 66.56, 85.28, 0.36); s += streak(p, 586.0, 170.56, 189.28, 0.36);

    return tint(vec3(1.0), s);
}

// Falls by two of its own heights, slanted by 9 degrees.
vec4 snow(vec2 p) {
    p = turned(p - vec2(476.0, 190.0), 9.0) + vec2(300.0, 750.0 - 416.0 * progress);
    p.y = mod(p.y, 208.0);
    float s = 0.0;

    s = max(s, dot_(p, vec2(40.0, 60.0), 2.0, 0.31)); s = max(s, dot_(p, vec2(70.0, 176.0), 1.6, 0.37));
    s = max(s, dot_(p, vec2(96.0, 120.0), 2.4, 0.43)); s = max(s, dot_(p, vec2(140.0, 34.0), 2.2, 0.53));
    s = max(s, dot_(p, vec2(170.0, 196.0), 1.6, 0.6)); s = max(s, dot_(p, vec2(192.0, 104.0), 3.6, 0.81));
    s = max(s, dot_(p, vec2(226.0, 160.0), 2.0, 0.72)); s = max(s, dot_(p, vec2(244.0, 20.0), 1.8, 0.76));
    s = max(s, dot_(p, vec2(268.0, 70.0), 3.2, 1.0)); s = max(s, dot_(p, vec2(300.0, 132.0), 2.2, 0.8));
    s = max(s, dot_(p, vec2(318.0, 190.0), 3.0, 1.0)); s = max(s, dot_(p, vec2(344.0, 30.0), 4.6, 1.0));
    s = max(s, dot_(p, vec2(366.0, 92.0), 1.8, 0.8)); s = max(s, dot_(p, vec2(388.0, 150.0), 2.6, 1.0));
    s = max(s, dot_(p, vec2(418.0, 58.0), 2.0, 0.8)); s = max(s, dot_(p, vec2(436.0, 176.0), 4.2, 1.0));
    s = max(s, dot_(p, vec2(452.0, 112.0), 2.4, 0.8)); s = max(s, dot_(p, vec2(476.0, 16.0), 1.8, 0.8));
    s = max(s, dot_(p, vec2(494.0, 140.0), 3.4, 1.0)); s = max(s, dot_(p, vec2(520.0, 76.0), 2.0, 0.8));
    s = max(s, dot_(p, vec2(540.0, 190.0), 2.6, 1.0)); s = max(s, dot_(p, vec2(556.0, 36.0), 3.0, 1.0));
    s = max(s, dot_(p, vec2(580.0, 120.0), 4.6, 1.0));

    return tint(vec3(1.0), s * light);
}

// Violet light behind a storm, once and again.
vec4 lightning(vec2 p) {
    float r = length((p - vec2(561.6, 69.8)) / vec2(560.0, 430.0));
    vec4 near = tint(vec3(0.914, 0.871, 1.0), 0.95);
    vec4 far = tint(vec3(0.694, 0.569, 0.918), 0.45);
    return (r < 0.42 ? mix(near, far, r / 0.42) : far * (1.0 - ramp(0.42, 0.72, r))) * flash;
}

// How much of the pixel the popup's rounded upper corners leave: the same curve
// as in corner.frag.
float corners(vec2 p) {
    vec2 q = vec2(abs(p.x - frame.x * 0.5) - frame.x * 0.5, -p.y) + vec2(reach);
    if (reach <= 0.0 || q.x <= 0.0 || q.y <= 0.0)
        return 1.0;

    vec2 a = pow(max(q, vec2(0.0001)), vec2(power - 1.0));
    float level = pow(a.x * q.x + a.y * q.y, 1.0 / power);
    vec2 slope = a / pow(max(level, 0.0001), power - 1.0);
    float d = (level - reach) / max(length(slope), 0.0001);

    return clamp(0.5 - d / max(fwidth(p.x), 0.0001), 0.0, 1.0);
}

void main() {
    vec2 place = qt_TexCoord0 * frame;
    vec2 p = vec2((place.x - frame.x) * 2.0 + 720.0, place.y * 2.0);
    px = max(fwidth(p.x), 0.0001);

    float down = clamp(p.y / 388.0, 0.0, 1.0);
    vec4 c = down < 0.5 ? mix(high, middle, down * 2.0) : mix(middle, low, down * 2.0 - 1.0);

    if (scene < 0.5) {
        c = over(sun(p, vec2(568.0, 132.0), 430.0, 0.0), c);
        c = over(rays(p, vec2(568.0, 132.0)), c);
    } else if (scene < 1.5) {
        c = over(stars(p), over(moon(p), c));
    } else if (scene < 2.5) {
        c = over(partly(p), over(sun(p, vec2(560.0, 118.0), 400.0, 1.0), c));
    } else if (scene < 3.5) {
        c = over(cloudy(p), c);
    } else if (scene < 4.5) {
        c = over(fog(p), c);
    } else if (scene < 5.5) {
        float r = length((p - vec2(604.8, 0.0)) / vec2(560.0, 330.0));
        float glow = r < 0.45 ? mix(0.5, 0.2, r / 0.45) : 0.2 * (1.0 - ramp(0.45, 1.0, r));
        c = over(rain(p), over(tint(vec3(0.698, 0.784, 0.835), glow), c));
    } else if (scene < 6.5) {
        float r = length((p - vec2(576.0, 54.3)) / vec2(560.0, 380.0));
        c = over(tint(vec3(0.494, 0.365, 0.694), 0.5 * (1.0 - ramp(0.0, 0.74, r))), c);
        c = over(lightning(p), over(rain(p), c));
    } else {
        c = over(snow(p), c);
    }

    // The shade that keeps the text readable, strongest where the text is.
    float across = place.x / max(frame.x, 1.0);
    float shade = across < 0.46 ? mix(1.0, 0.86, ramp(0.34, 0.46, across))
        : across < 0.57 ? mix(0.86, 0.48, ramp(0.46, 0.57, across))
        : across < 0.70 ? mix(0.48, 0.14, ramp(0.57, 0.70, across)) : 0.14 * (1.0 - ramp(0.70, 0.82, across));
    c = over(veil * shade, c);

    // Into the surface below.
    float end = down < 0.86 ? 0.3 * ramp(0.77, 0.86, down)
        : down < 0.93 ? mix(0.3, 0.78, ramp(0.86, 0.93, down)) : mix(0.78, 1.0, ramp(0.93, 0.98, down));
    c = over(surface * end, c);
    c = over(surface * ramp(368.0, 382.4, p.y), c);

    // Less than one step of a colour channel, so that the dark skies show no bands.
    float grain = fract(sin(dot(gl_FragCoord.xy, vec2(12.9898, 78.233))) * 43758.5453) - 0.5;
    c.rgb = clamp(c.rgb + grain / 255.0, 0.0, 1.0);

    fragColor = c * (corners(place) * qt_Opacity);
}
