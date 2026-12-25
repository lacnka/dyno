#include "fade.hpp"

#include <GLES3/gl3.h>

#include <algorithm>
#include <array>

namespace Titlebars {
    namespace {
        // One triangle over everything: the scissor box and the stencil cut it.
        constexpr const char* VERTEX = R"(#version 300 es
void main() {
    gl_Position = vec4(gl_VertexID == 1 ? 3.0 : -1.0, gl_VertexID == 2 ? 3.0 : -1.0, 0.0, 1.0);
}
)";

        // The weights the eye gives to red, green and blue, as `saturate()` of
        // CSS has them. Alpha is left as it is, and with it a rotated or scaled
        // screen needs no thought: a pixel is only ever mixed with itself.
        constexpr const char* FRAGMENT = R"(#version 300 es
precision highp float;
uniform highp sampler2D seen;
uniform float strength;
out vec4 colour;
void main() {
    vec4 now = texelFetch(seen, ivec2(gl_FragCoord.xy), 0);
    colour = vec4(mix(now.rgb, vec3(dot(now.rgb, vec3(0.2126, 0.7152, 0.0722))), strength), now.a);
}
)";

        GLuint g_program  = 0;
        GLint  g_strength = -1;
        GLuint g_shape    = 0; // a vertex array without anything in it
        bool   g_broken   = false;

        // A copy of the screen to read from while it is drawn on.
        struct {
            GLuint  texture = 0, target = 0;
            GLsizei width = 0, height = 0;
            GLenum  format = 0;
        } g_copy;

        GLuint shader(GLenum kind, const char* text) {
            const GLuint SHADER = glCreateShader(kind);
            glShaderSource(SHADER, 1, &text, nullptr);
            glCompileShader(SHADER);
            return SHADER;
        }

        bool build() {
            if (g_program || g_broken)
                return !g_broken;

            const std::array PARTS = {shader(GL_VERTEX_SHADER, VERTEX), shader(GL_FRAGMENT_SHADER, FRAGMENT)};
            g_program              = glCreateProgram();
            for (const GLuint PART : PARTS)
                glAttachShader(g_program, PART);
            glLinkProgram(g_program);
            for (const GLuint PART : PARTS)
                glDeleteShader(PART);

            GLint linked = GL_FALSE;
            glGetProgramiv(g_program, GL_LINK_STATUS, &linked);
            if (linked != GL_TRUE) {
                // Asked once: windows then simply keep their colours.
                glDeleteProgram(g_program);
                g_program = 0;
                g_broken  = true;
                return false;
            }
            g_strength = glGetUniformLocation(g_program, "strength");
            glGenVertexArrays(1, &g_shape);
            return true;
        }

        void forgetCopy() {
            glDeleteFramebuffers(1, &g_copy.target);
            glDeleteTextures(1, &g_copy.texture);
            g_copy = {};
        }

        // As fine as the screen itself (10 bits, or more with HDR), and big enough
        // for every screen, so two of them do not make it again at every frame.
        bool copyFor(GLsizei width, GLsizei height, GLenum format) {
            if (g_copy.texture && g_copy.format == format && g_copy.width >= width && g_copy.height >= height)
                return true;
            width  = std::max(width, g_copy.width);
            height = std::max(height, g_copy.height);
            forgetCopy();
            glGenTextures(1, &g_copy.texture);
            glBindTexture(GL_TEXTURE_2D, g_copy.texture);
            glTexStorage2D(GL_TEXTURE_2D, 1, format, width, height);
            glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_MIN_FILTER, GL_NEAREST);
            glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_MAG_FILTER, GL_NEAREST);
            glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_WRAP_S, GL_CLAMP_TO_EDGE);
            glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_WRAP_T, GL_CLAMP_TO_EDGE);
            glGenFramebuffers(1, &g_copy.target);
            glBindFramebuffer(GL_DRAW_FRAMEBUFFER, g_copy.target);
            glFramebufferTexture2D(GL_DRAW_FRAMEBUFFER, GL_COLOR_ATTACHMENT0, GL_TEXTURE_2D, g_copy.texture, 0);
            if (glCheckFramebufferStatus(GL_DRAW_FRAMEBUFFER) != GL_FRAMEBUFFER_COMPLETE) {
                forgetCopy();
                return false;
            }
            g_copy.width  = width;
            g_copy.height = height;
            g_copy.format = format;
            return true;
        }

        GLint number(GLenum name) {
            GLint value = 0;
            glGetIntegerv(name, &value);
            return value;
        }
    }

    void fadeColours(float strength) {
        if (strength <= 0 || !build())
            return;

        std::array<GLint, 4> screen{}, box{};
        glGetIntegerv(GL_VIEWPORT, screen.data());
        glGetIntegerv(GL_SCISSOR_BOX, box.data());
        const GLint LEFT = std::max(box[0], 0), BOTTOM = std::max(box[1], 0);
        const GLint RIGHT = std::min(box[0] + box[2], screen[0] + screen[2]), TOP = std::min(box[1] + box[3], screen[1] + screen[3]);
        if (RIGHT <= LEFT || TOP <= BOTTOM)
            return;

        const GLint     TARGET = number(GL_DRAW_FRAMEBUFFER_BINDING), READ = number(GL_READ_FRAMEBUFFER_BINDING);
        const GLint     PROGRAM = number(GL_CURRENT_PROGRAM), SHAPE = number(GL_VERTEX_ARRAY_BINDING), UNIT = number(GL_ACTIVE_TEXTURE);
        const GLboolean BLENDS = glIsEnabled(GL_BLEND);

        glActiveTexture(GL_TEXTURE0);
        const GLint TEXTURE = number(GL_TEXTURE_BINDING_2D);

        glBindFramebuffer(GL_READ_FRAMEBUFFER, TARGET);
        GLint bits = 8;
        glGetFramebufferAttachmentParameteriv(GL_READ_FRAMEBUFFER, TARGET ? GL_COLOR_ATTACHMENT0 : GL_BACK, GL_FRAMEBUFFER_ATTACHMENT_RED_SIZE, &bits);

        if (copyFor(screen[0] + screen[2], screen[1] + screen[3], bits > 10 ? GL_RGBA16F : bits > 8 ? GL_RGB10_A2 : GL_RGBA8)) {
            glBindFramebuffer(GL_DRAW_FRAMEBUFFER, g_copy.target);
            glBlitFramebuffer(LEFT, BOTTOM, RIGHT, TOP, LEFT, BOTTOM, RIGHT, TOP, GL_COLOR_BUFFER_BIT, GL_NEAREST);
            glBindFramebuffer(GL_DRAW_FRAMEBUFFER, TARGET);

            glDisable(GL_BLEND);
            // What is see-through stays so.
            glColorMask(GL_TRUE, GL_TRUE, GL_TRUE, GL_FALSE);
            glUseProgram(g_program);
            glUniform1f(g_strength, std::min(strength, 1.F));
            glBindVertexArray(g_shape);
            glBindTexture(GL_TEXTURE_2D, g_copy.texture);
            glDrawArrays(GL_TRIANGLES, 0, 3);
            glColorMask(GL_TRUE, GL_TRUE, GL_TRUE, GL_TRUE);
            if (BLENDS)
                glEnable(GL_BLEND);
        }

        glBindFramebuffer(GL_DRAW_FRAMEBUFFER, TARGET);
        glBindFramebuffer(GL_READ_FRAMEBUFFER, READ);
        glBindTexture(GL_TEXTURE_2D, TEXTURE);
        glActiveTexture(UNIT);
        glBindVertexArray(SHAPE);
        glUseProgram(PROGRAM);
    }

    void forgetFade() {
        if (g_copy.texture)
            forgetCopy();
        if (g_program) {
            glDeleteProgram(g_program);
            glDeleteVertexArrays(1, &g_shape);
        }
        g_program = g_shape = 0;
        g_strength = -1;
        g_broken   = false;
    }
}
