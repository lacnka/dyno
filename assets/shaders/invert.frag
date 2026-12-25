#version 300 es
// DynoShell colour filter (Settings > Accessibility), applied by Hyprland as
// decoration:screen_shader. SPDX-License-Identifier: GPL-3.0-or-later
precision highp float;
in vec2 v_texcoord;
uniform sampler2D tex;
out vec4 fragColor;

// Inverted colours.
void main() {
    vec4 c = texture(tex, v_texcoord);
    fragColor = vec4(vec3(1.0) - c.rgb, c.a);
}
