#include "paint.hpp"

#include <algorithm>
#include <cmath>
#include <pango/pangocairo.h>

namespace Titlebars {
    static void source(cairo_t* cr, const Color& c, double alpha = 1) {
        cairo_set_source_rgba(cr, c.r, c.g, c.b, c.a * alpha);
    }

    cairo_surface_t* paintButtons(const Options& o, const ButtonState& state, double scale) {
        static const Color COLORS[BUTTON_COUNT] = {{1.0, 0.373, 0.341, 1}, {0.996, 0.737, 0.180, 1}, {0.157, 0.784, 0.251, 1}};
        static const Color SIGNS[BUTTON_COUNT]  = {{0.30, 0.02, 0.01, 1}, {0.36, 0.20, 0.00, 1}, {0.01, 0.24, 0.02, 1}};
        static const Color GREY                 = {0.5, 0.5, 0.52, 0.55};

        const int          width   = static_cast<int>(std::ceil((o.buttonsWidth() + BUTTONS_BLEED * 2) * scale));
        const int          height  = static_cast<int>(std::ceil((o.button + BUTTONS_BLEED * 2) * scale));
        auto*              surface = cairo_image_surface_create(CAIRO_FORMAT_ARGB32, width, height);
        auto*              cr      = cairo_create(surface);
        cairo_scale(cr, scale, scale);
        cairo_translate(cr, BUTTONS_BLEED, BUTTONS_BLEED);

        const double radius  = o.button / 2.0;
        const bool   colored = state.focused || state.hovered || !o.greyIdle;
        for (int i = 0; i < BUTTON_COUNT; ++i) {
            const double cx = radius + i * (o.button + o.gap);
            const double cy = radius;

            cairo_new_path(cr);
            cairo_arc(cr, cx, cy, radius, 0, 2 * M_PI);
            source(cr, colored ? COLORS[i] : GREY);
            cairo_fill_preserve(cr);
            if (state.pressed == i) {
                cairo_set_source_rgba(cr, 0, 0, 0, 0.25);
                cairo_fill_preserve(cr);
            }
            cairo_new_path(cr);
            if (colored) {
                // a thin darker edge, like the real ones
                cairo_arc(cr, cx, cy, radius - 0.25, 0, 2 * M_PI);
                cairo_set_line_width(cr, 0.5);
                cairo_set_source_rgba(cr, 0, 0, 0, 0.18);
                cairo_stroke(cr);
            }

            if (!state.hovered)
                continue;

            const double arm = o.button * 0.23;
            source(cr, SIGNS[i], 0.85);
            cairo_set_line_width(cr, std::max(1.0, o.button * 0.115));
            cairo_set_line_cap(cr, CAIRO_LINE_CAP_ROUND);
            if (i == BUTTON_CLOSE) {
                const double d = arm * 0.86;
                cairo_move_to(cr, cx - d, cy - d);
                cairo_line_to(cr, cx + d, cy + d);
                cairo_move_to(cr, cx + d, cy - d);
                cairo_line_to(cr, cx - d, cy + d);
            } else {
                cairo_move_to(cr, cx - arm, cy);
                cairo_line_to(cr, cx + arm, cy);
                if (i == BUTTON_MENU) {
                    cairo_move_to(cr, cx, cy - arm);
                    cairo_line_to(cr, cx, cy + arm);
                }
            }
            cairo_stroke(cr);
        }

        cairo_destroy(cr);
        cairo_surface_flush(surface);
        return surface;
    }

    Title paintTitle(const Options& o, const std::string& text, const Color& color, double scale, int room) {
        if (text.empty() || room < 8)
            return {};

        // One line, whatever the app puts in its title.
        std::string line = text;
        for (char& c : line) {
            if (static_cast<unsigned char>(c) < 0x20)
                c = ' ';
        }

        auto* probe  = cairo_image_surface_create(CAIRO_FORMAT_ARGB32, 1, 1);
        auto* cr     = cairo_create(probe);
        auto* layout = pango_cairo_create_layout(cr);
        auto* font   = pango_font_description_from_string(o.font.c_str());
        pango_font_description_set_absolute_size(font, o.textSize * scale * PANGO_SCALE);
        pango_font_description_set_weight(font, static_cast<PangoWeight>(o.weight));
        pango_layout_set_font_description(layout, font);
        pango_layout_set_single_paragraph_mode(layout, TRUE);
        pango_layout_set_ellipsize(layout, PANGO_ELLIPSIZE_END);
        pango_layout_set_width(layout, room * PANGO_SCALE);
        pango_layout_set_text(layout, line.c_str(), static_cast<int>(line.size()));

        PangoRectangle box;
        pango_layout_get_pixel_extents(layout, nullptr, &box);
        Title title;
        title.cut = pango_layout_is_ellipsized(layout);
        if (box.width > 0 && box.height > 0) {
            title.surface = cairo_image_surface_create(CAIRO_FORMAT_ARGB32, box.width, box.height);
            auto* draw    = cairo_create(title.surface);
            // no colour fringes: the text lies on a bar that may be see-through
            auto* options = cairo_font_options_create();
            cairo_font_options_set_antialias(options, CAIRO_ANTIALIAS_GRAY);
            cairo_font_options_set_hint_metrics(options, CAIRO_HINT_METRICS_ON);
            pango_cairo_context_set_font_options(pango_layout_get_context(layout), options);
            pango_layout_context_changed(layout);
            cairo_translate(draw, -box.x, -box.y);
            source(draw, color);
            pango_cairo_show_layout(draw, layout);
            cairo_font_options_destroy(options);
            cairo_destroy(draw);
            cairo_surface_flush(title.surface);
        }

        pango_font_description_free(font);
        g_object_unref(layout);
        cairo_destroy(cr);
        cairo_surface_destroy(probe);
        return title;
    }

    double sidePadding(const Options& o, const Bar& bar) {
        // How far the round corner reaches in at the height of the top of a button.
        const double top   = (o.height - o.button) / 2.0;
        const double above = std::max(0.0, bar.rounding - top);
        const double inset = bar.rounding - std::sqrt(std::max(0.0, bar.rounding * bar.rounding - above * above));
        return std::max<double>(o.padding, std::ceil(inset + top * 0.8));
    }

    double buttonsLeft(const Options& o, const Bar& bar) {
        const double padding = sidePadding(o, bar);
        return o.buttonsRight ? bar.width - padding - o.buttonsWidth() : padding;
    }

    Button buttonAt(const Options& o, const Bar& bar, double x, double y) {
        if (y < 0 || y >= o.height)
            return BUTTON_NONE;
        const double from  = x - buttonsLeft(o, bar);
        const double slack = o.gap / 2.0;
        if (from < -slack || from >= o.buttonsWidth() + slack)
            return BUTTON_NONE;
        return static_cast<Button>(std::clamp(static_cast<int>((from + slack) / (o.button + o.gap)), 0, BUTTON_COUNT - 1));
    }

    TitlePlace titlePlace(const Options& o, const Bar& bar, double titleWidth) {
        const double padding = sidePadding(o, bar);
        const double side    = padding + o.buttonsWidth() + std::max(8, o.gap);
        const double left    = o.buttonsRight ? padding : side;
        const double right   = bar.width - (o.buttonsRight ? side : padding);
        const double room    = std::max(0.0, right - left);
        const double width   = std::min(titleWidth, room);

        const double at = o.align == ALIGN_LEFT ? left : o.align == ALIGN_RIGHT ? right - width : (bar.width - width) / 2;
        return {std::clamp(at, left, std::max(left, right - width)), room};
    }
}
