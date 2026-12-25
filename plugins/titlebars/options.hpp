// What the user chose for the title bars and for windows without focus. Nothing in here knows Hyprland, so it
// is built and tested on its own (tests/titlebars).
#pragma once

#include <array>
#include <cstdint>
#include <string>
#include <vector>

namespace Titlebars {
    struct Color {
        double r = 0, g = 0, b = 0, a = 1;

        bool   operator==(const Color&) const = default;
    };

    enum Look : uint8_t {
        LOOK_THEME = 0,
        LOOK_GLASS,
        LOOK_BLACK,
        LOOK_COUNT,
    };

    // The colours of one look, for the focused window and for the others.
    struct Palette {
        Color bar      = {0.13, 0.13, 0.14, 1};
        Color barIdle  = {0.11, 0.11, 0.12, 1};
        Color text     = {1, 1, 1, 1};
        Color textIdle = {1, 1, 1, 0.5};
        Color line     = {1, 1, 1, 0.08};

        bool  operator==(const Palette&) const = default;
    };

    enum Show : uint8_t {
        SHOW_AUTO = 0, // every window that does not draw a bar of its own
        SHOW_ALWAYS,
        SHOW_NEVER,
    };

    enum Align : uint8_t {
        ALIGN_LEFT = 0,
        ALIGN_CENTER,
        ALIGN_RIGHT,
    };

    enum DoubleClick : uint8_t {
        DOUBLE_MAXIMISE = 0,
        DOUBLE_MINIMISE,
        DOUBLE_NOTHING,
    };

    struct App {
        std::string match; // window class, * stands for any text
        Show        show = SHOW_AUTO;
        int         look = -1; // -1: the look all windows have

        bool        operator==(const App&) const = default;
    };

    struct Options {
        int                             height       = 32;
        int                             button       = 13;
        int                             gap          = 8;
        int                             padding      = 13;
        bool                            buttonsRight = false;
        bool                            greyIdle     = true;
        bool                            floatingOnly = false;
        bool                            line         = true;
        bool                            title        = true;
        Align                           align        = ALIGN_CENTER;
        std::string                     font         = "Sans";
        int                             textSize     = 13;
        int                             weight       = 600;
        Look                            look         = LOOK_THEME;
        std::array<Palette, LOOK_COUNT> palettes;
        DoubleClick                     doubleClick  = DOUBLE_MAXIMISE;
        int                             doubleTime   = 400; // milliseconds between the two presses
        std::string                     hidden       = "special:hidden"; // where a minimised window goes
        std::vector<App>                apps;
        bool                            bars         = true; // false: only what follows
        int                             fade         = 0;    // how much colour windows without focus lose, of 100

        bool                            operator==(const Options&) const = default;

        // The rule for a window class; the last one that fits wins.
        const App*     appFor(const std::string& windowClass) const;
        const Palette& paletteFor(const App* app) const;
        int            buttonsWidth() const; // the three buttons with the gaps between them
    };

    // Reads "height=32&font=Inter%20Display&app=org.kde.*|never|glass&…". Every
    // value is percent-encoded. A key that is left out has its default, a key
    // this version does not know is skipped, and a bad number is put in range.
    Options     parseOptions(const std::string& query);

    bool        globMatches(const std::string& pattern, const std::string& text);
    std::string decodePercent(const std::string& text);
    // The text as a JSON string, with its quotes.
    std::string jsonString(const std::string& text);
}
