#version 300 es
// DynoShell colour filter (Settings > Accessibility), applied by Hyprland as
// decoration:screen_shader. SPDX-License-Identifier: GPL-3.0-or-later
precision highp float;
in vec2 v_texcoord;
uniform sampler2D tex;
out vec4 fragColor;

// Greyscale: Rec. 709 luminance.
void main() {
    vec4 c = texture(tex, v_texcoord);
    float y = dot(c.rgb, vec3(0.2126, 0.7152, 0.0722));
    fragColor = vec4(vec3(y), c.a);
}
