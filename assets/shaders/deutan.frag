#version 300 es
// DynoShell colour filter (Settings > Accessibility), applied by Hyprland as
// decoration:screen_shader. SPDX-License-Identifier: GPL-3.0-or-later
precision highp float;
in vec2 v_texcoord;
uniform sampler2D tex;
out vec4 fragColor;

// Colour correction (daltonisation) for red-green (deuteranopia: less sensitive to green).
// The colour is simulated as the eye sees it in LMS space, and the lost
// difference is moved into channels that are still seen.
const mat3 RGB_TO_LMS = mat3(
    17.8824, 3.45565, 0.0299566,
    43.5161, 27.1554, 0.184309,
    4.11935, 3.86714, 1.46709);
const mat3 LMS_TO_RGB = mat3(
    0.0809444479, -0.0102485335, -0.000365296938,
    -0.130504409, 0.0540193266, -0.00412161469,
    0.116721066, -0.113614708, 0.693511405);
// Row-major in the source, so it is transposed below.
const mat3 SIMULATE = mat3(
        1.0, 0.0, 0.0,
        0.494207, 0.0, 1.24827,
        0.0, 0.0, 1.0);

void main() {
    vec4 c = texture(tex, v_texcoord);
    vec3 lms = RGB_TO_LMS * c.rgb;
    vec3 seen = LMS_TO_RGB * (transpose(SIMULATE) * lms);
    vec3 lost = c.rgb - seen;
    vec3 shift = vec3(0.0, lost.r * 0.7 + lost.g, lost.r * 0.7 + lost.b);
    fragColor = vec4(clamp(c.rgb + shift, 0.0, 1.0), c.a);
}
