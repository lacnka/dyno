#version 440

// Draws one filled shape with an outline inside its edge: a rectangle whose
// corners are superellipses (power 2 is a circle, more is a squircle), or a
// notch, which hangs from its top edge with shoulders that curve outwards.
// Used by components/theme/SmoothRectangle.qml. After a change run
// scripts/build-shaders.sh, which writes corner.frag.qsb: that is what ships.
//
// The edge is anti-aliased from the distance to the outline, so it stays
// smooth at every size, scale and step of the Island's morph.
//
// With "glass" above zero the shape is a pane of liquid glass (R76): light
// catches its rim on the side it comes from and, weaker, on the far side, and
// the pane is clearer near its rim, as thick glass is. What is behind it comes
// from Hyprland, which blurs it. A pane casts its shadow itself, around it and
// never under it, where a shadow would only make the glass dark.

layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;

layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    // Exponent of the corners.
    float power;
    // How far the lower corners reach along the edges.
    float reach;
    // The same for the upper corners. Below zero: the size of the shoulders.
    float upper;
    float strokeWidth;
    // The item that is drawn on, and where the shape is in it.
    vec2 frame;
    vec4 box;
    // A gradient from one colour to the other in the direction of "along".
    vec4 fill;
    vec4 fillEnd;
    vec4 stroke;
    vec2 along;
    // How strong the light on the rim is: 0 is no glass.
    float glass;
    float shadeBlur;
    float shadeSpread;
    // How much of the light the far side of the rim catches.
    float farLight;
    // How wide the rim is (1 is as it comes), how thick the pane looks, how much
    // the rim splits the light into its colours, and how strong its grain is.
    float rimWidth;
    float thickness;
    float rainbow;
    float grain;
    vec4 rimColour;
    // Where the light comes from, one long.
    vec2 light;
    // Its shadow: the colour, and how far it is moved.
    vec4 shade;
    vec2 shadeOffset;
};

// Distance from a superellipse of radius r around the origin, seen from its
// first quadrant: the value over the length of its slope, which is exact on
// the outline, where it matters.
float arc(vec2 q, float r) {
    vec2 a = pow(max(q, vec2(0.0001)), vec2(power - 1.0));
    float level = pow(a.x * q.x + a.y * q.y, 1.0 / power);
    vec2 slope = a / pow(max(level, 0.0001), power - 1.0);

    return (level - r) / max(length(slope), 0.0001);
}

// Distance from the outline: negative inside. Left and right are the same.
float outline(vec2 p) {
    vec2 size = box.zw;
    float side = abs(p.x - size.x * 0.5) - size.x * 0.5;
    float shoulder = -upper;

    // As high as the shoulders: what is outside the arc that joins the body
    // to the top edge, and beside its tip.
    if (shoulder > 0.0 && p.y < shoulder)
        return side < shoulder ? -arc(vec2(shoulder - side, shoulder - p.y), shoulder) : length(vec2(side - shoulder, max(p.y, 0.0)));

    // The lower corners may start above the middle, never below it.
    bool lower = p.y > min(size.y * 0.5, size.y - reach);

    // Hanging from the top: there is no upper edge.
    if (!lower && upper <= 0.0)
        return side;

    float r = lower ? reach : upper;
    vec2 q = vec2(side, lower ? p.y - size.y : -p.y) + vec2(r);

    return q.x > 0.0 && q.y > 0.0 ? arc(q, r) : max(q.x, q.y) - r;
}

// How far it is from the outline to the middle, at most.
float middle() {
    return max(min(box.z * 0.5, upper <= 0.0 ? box.w : box.w * 0.5), 0.0001);
}

// How far inside the outline, for the light in a pane. -outline() has a crease
// from every corner to the middle, where the nearest edge changes, and light
// shows it. Here the lines of one depth are rounded rectangles too, and each is
// rounder than the one around it: so far in as d, its corners have the radius
// r + d, until it is as round as it can be. (HyprGlass does it this way.)
float within(vec2 p) {
    float exact = -outline(p);
    vec2 size = box.zw;
    bool hanging = upper <= 0.0;
    bool lower = hanging || p.y > min(size.y * 0.5, size.y - reach);

    if (exact <= 0.0)
        return exact;

    // From the nearest side, and from the lower or the upper edge.
    vec2 edge = vec2(size.x * 0.5 - abs(p.x - size.x * 0.5), lower ? size.y - p.y : p.y);
    float most = middle();

    // The circle that cuts the corner as far off as the superellipse does.
    float r = min((lower ? reach : upper) * (1.0 - pow(0.5, 1.0 / power)) / 0.29289, most);
    float depth = min(edge.x, edge.y);

    // The corner of that line around p has its centre at r + 2d from both edges.
    vec2 a = r - edge;
    float b = 2.0 * (a.x + a.y) - r;
    float root = b * b - 7.0 * (dot(a, a) - r * r);

    if (root >= 0.0) {
        float d = (sqrt(root) - b) / 7.0;

        if (min(a.x, a.y) + 2.0 * d >= 0.0)
            depth = d;
    }

    // As round as can be: the lines of a capsule.
    vec2 c = max(most - edge, vec2(0.0));
    depth = max(depth, most - length(c));

    // The shoulders keep their own lines.
    float own = hanging ? smoothstep(-upper, -upper + size.y * 0.4, p.y) : 1.0;

    return mix(exact, depth, smoothstep(0.5, 5.0, exact) * own);
}

void main() {
    vec2 p = qt_TexCoord0 * frame - box.xy;
    float pixel = max(max(fwidth(p.x), fwidth(p.y)), 0.0001);
    float d = outline(p);

    float shape = clamp(0.5 - d / pixel, 0.0, 1.0);
    float inner = strokeWidth > 0.0 ? clamp(0.5 - (d + strokeWidth) / pixel, 0.0, 1.0) : 1.0;

    vec2 part = clamp(p / max(box.zw, vec2(0.0001)), 0.0, 1.0);
    vec4 body = mix(fill, fillEnd, dot(part, along));

    if (glass <= 0.0) {
        fragColor = mix(stroke, body, inner) * (shape * qt_Opacity);
        return;
    }

    float depth = max(within(p), 0.0);

    // Which way the rim faces, and how much of the light it catches.
    vec2 step = vec2(0.75, 0.0);
    vec2 facing = vec2(within(p - step.xy) - within(p + step.xy), within(p - step.yx) - within(p + step.yx));
    float towards = dot(facing / max(length(facing), 0.0001), light);
    float lit = pow(max(towards, 0.0), 1.6) + farLight * pow(max(-towards, 0.0), 2.2);

    // In a small pane the light of two sides would meet in a sharp line.
    float rest = 1.0 - smoothstep(0.25, 0.85, depth / middle());

    // The bright line on the rim, one for each of red, green and blue: with a
    // rainbow they lie behind each other, as behind the edge of a prism.
    vec3 off = depth - 0.4 - rainbow * rimWidth * vec3(0.0, 1.0, 2.0);
    vec3 line = exp(-pow(max(off, -0.5 * off * rainbow) / (0.85 * rimWidth), vec3(2.0))) * (0.2 + 0.8 * lit);

    line *= 1.0 - 0.35 * rainbow;

    // The glow it throws into the pane, and the fine shade behind them that
    // gives the glass its thickness.
    float deep = 0.5 + thickness;
    float glow = exp(-depth / (7.0 * deep * rimWidth)) * lit * rest * 0.34;
    float thick = exp(-pow((depth - 4.5 * deep) / (3.0 * deep), 2.0)) * (1.0 - min(lit, 1.0)) * rest * 0.2 * thickness;

    vec4 pane = body * mix(0.8, 1.0, smoothstep(0.0, min(9.0 * deep, middle() * 0.85), depth));

    pane = mix(pane, vec4(0.0, 0.0, 0.0, 1.0), thick * glass);

    // Grain, one speck for each pixel of the screen.
    float speck = fract(sin(dot(floor(p / pixel), vec2(12.9898, 78.233))) * 43758.5453) - 0.5;
    pane.rgb = clamp(pane.rgb + speck * grain * 0.14, vec3(0.0), vec3(pane.a));

    pane = mix(stroke, pane, inner);

    vec3 shine = clamp((line * 1.1 + glow) * glass, 0.0, 1.0);
    float most = max(shine.r, max(shine.g, shine.b));
    pane = vec4(mix(pane.rgb, rimColour.rgb, shine), mix(pane.a, 1.0, most));

    float away = outline(p - shadeOffset) - shadeSpread;
    float soft = max(shadeBlur, 0.5);
    vec4 around = shade * (1.0 - smoothstep(-soft, soft, away));

    fragColor = mix(around, pane, shape) * qt_Opacity;
}
