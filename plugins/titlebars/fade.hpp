// Takes colour out of a part of the screen (R77). Only OpenGL ES 3 in here, and
// nothing of Hyprland: who asks says where, with a scissor box and the stencil.
#pragma once

namespace Titlebars {
    // Mixes what is drawn so far with its own grey, `strength` 0 (all colour) to
    // 1 (grey), inside the scissor box and where the stencil test passes. Every
    // state of OpenGL that Hyprland remembers is given back as it was.
    void fadeColours(float strength);

    // Frees what fadeColours made. Needs the same OpenGL context.
    void forgetFade();
}
