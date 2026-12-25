// Draws the parts of a title bar with cairo and pango: the three buttons and the
// title. Hyprland is not needed, so the same code makes the pictures in the tests.
#pragma once

#include "options.hpp"

#include <cairo/cairo.h>
#include <string>

namespace Titlebars {
    enum Button : int8_t {
        BUTTON_NONE = -1,
        BUTTON_CLOSE,
        BUTTON_MINIMISE,
        BUTTON_MENU,
        BUTTON_COUNT,
    };

    struct ButtonState {
        bool   focused = true;
        bool   hovered = false; // the pointer is on the group: colours and signs show
        Button pressed = BUTTON_NONE;

        bool   operator==(const ButtonState&) const = default;
    };

    // Buttons have one pixel of room on every side for smooth edges.
    constexpr int    BUTTONS_BLEED = 1;

    cairo_surface_t* paintButtons(const Options& options, const ButtonState& state, double scale);

    struct Title {
        cairo_surface_t* surface = nullptr; // null: there is no room or no text
        bool             cut     = false;   // it did not fit in `room`
    };
    // `room` is in real pixels.
    Title paintTitle(const Options& options, const std::string& text, const Color& color, double scale, int room);

    // Where things are, measured from the left and the top of the bar.
    struct Bar {
        double width    = 0;
        double rounding = 0; // of the window: a very round corner pushes the buttons inwards
    };
    double sidePadding(const Options& options, const Bar& bar);
    double buttonsLeft(const Options& options, const Bar& bar);
    // The button at this place. The spot that reacts is as tall as the bar.
    Button buttonAt(const Options& options, const Bar& bar, double x, double y);
    // The left edge of the title and the room it has: it stays in the middle of
    // the whole bar as long as it does not touch the buttons.
    struct TitlePlace {
        double left = 0;
        double room = 0;
    };
    TitlePlace titlePlace(const Options& options, const Bar& bar, double titleWidth);
}
