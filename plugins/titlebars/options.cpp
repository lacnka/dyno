#include "options.hpp"

#include <algorithm>
#include <cctype>
#include <cstdlib>

namespace Titlebars {
    static int hexDigit(char c) {
        if (c >= '0' && c <= '9')
            return c - '0';
        if (c >= 'a' && c <= 'f')
            return c - 'a' + 10;
        if (c >= 'A' && c <= 'F')
            return c - 'A' + 10;
        return -1;
    }

    std::string decodePercent(const std::string& text) {
        std::string out;
        out.reserve(text.size());
        for (size_t i = 0; i < text.size(); ++i) {
            if (text[i] == '%' && i + 2 < text.size() && hexDigit(text[i + 1]) >= 0 && hexDigit(text[i + 2]) >= 0) {
                out += static_cast<char>(hexDigit(text[i + 1]) * 16 + hexDigit(text[i + 2]));
                i += 2;
            } else
                out += text[i];
        }
        return out;
    }

    static std::vector<std::string> split(const std::string& text, char by) {
        std::vector<std::string> parts;
        size_t                   from = 0;
        while (true) {
            const size_t at = text.find(by, from);
            parts.push_back(text.substr(from, at == std::string::npos ? at : at - from));
            if (at == std::string::npos)
                return parts;
            from = at + 1;
        }
    }

    static int number(const std::string& text, int fallback, int low, int high) {
        char*      end   = nullptr;
        const long value = std::strtol(text.c_str(), &end, 10);
        if (end == text.c_str())
            return fallback;
        return static_cast<int>(std::clamp<long>(value, low, high));
    }

    // RRGGBBAA
    static Color color(const std::string& text, const Color& fallback) {
        if (text.size() != 8 || std::ranges::any_of(text, [](char c) { return hexDigit(c) < 0; }))
            return fallback;
        const auto part = [&](size_t i) { return (hexDigit(text[i]) * 16 + hexDigit(text[i + 1])) / 255.0; };
        return {part(0), part(2), part(4), part(6)};
    }

    static int lookByName(const std::string& name) {
        return name == "theme" ? LOOK_THEME : name == "glass" ? LOOK_GLASS : name == "black" ? LOOK_BLACK : -1;
    }

    // bar,bar of unfocused windows,text,text of unfocused windows,line
    static Palette palette(const std::string& text) {
        Palette    p;
        const auto parts = split(text, ',');
        if (parts.size() != 5)
            return p;
        p.bar      = color(parts[0], p.bar);
        p.barIdle  = color(parts[1], p.barIdle);
        p.text     = color(parts[2], p.text);
        p.textIdle = color(parts[3], p.textIdle);
        p.line     = color(parts[4], p.line);
        return p;
    }

    static App app(const std::string& text) {
        App        a;
        const auto parts = split(text, '|');
        a.match          = parts[0];
        if (parts.size() > 1)
            a.show = parts[1] == "always" ? SHOW_ALWAYS : parts[1] == "never" ? SHOW_NEVER : SHOW_AUTO;
        if (parts.size() > 2)
            a.look = lookByName(parts[2]);
        return a;
    }

    Options parseOptions(const std::string& query) {
        Options o;
        for (const auto& pair : split(query, '&')) {
            const size_t eq = pair.find('=');
            if (eq == std::string::npos)
                continue;
            const std::string key   = pair.substr(0, eq);
            const std::string value = decodePercent(pair.substr(eq + 1));
            const bool        on    = value == "1";

            if (key == "height")
                o.height = number(value, o.height, 18, 80);
            else if (key == "button")
                o.button = number(value, o.button, 6, 40);
            else if (key == "gap")
                o.gap = number(value, o.gap, 0, 40);
            else if (key == "padding")
                o.padding = number(value, o.padding, 0, 80);
            else if (key == "side")
                o.buttonsRight = value == "right";
            else if (key == "grey")
                o.greyIdle = on;
            else if (key == "floating")
                o.floatingOnly = on;
            else if (key == "line")
                o.line = on;
            else if (key == "title")
                o.title = on;
            else if (key == "align")
                o.align = value == "left" ? ALIGN_LEFT : value == "right" ? ALIGN_RIGHT : ALIGN_CENTER;
            else if (key == "font" && !value.empty())
                o.font = value;
            else if (key == "size")
                o.textSize = number(value, o.textSize, 6, 40);
            else if (key == "weight")
                o.weight = number(value, o.weight, 100, 1000);
            else if (key == "look")
                o.look = static_cast<Look>(std::max(0, lookByName(value)));
            else if (key == "theme" || key == "glass" || key == "black")
                o.palettes[lookByName(key)] = palette(value);
            else if (key == "double")
                o.doubleClick = value == "minimise" ? DOUBLE_MINIMISE : value == "nothing" ? DOUBLE_NOTHING : DOUBLE_MAXIMISE;
            else if (key == "doubletime")
                o.doubleTime = number(value, o.doubleTime, 100, 2000);
            else if (key == "hidden" && value.starts_with("special:"))
                o.hidden = value;
            else if (key == "bars")
                o.bars = on;
            else if (key == "fade")
                o.fade = number(value, o.fade, 0, 100);
            else if (key == "app" && !value.empty())
                o.apps.push_back(app(value));
        }
        // The buttons always fit in the bar.
        o.button = std::min(o.button, o.height - 6);
        return o;
    }

    bool globMatches(const std::string& pattern, const std::string& text) {
        const auto same = [](char a, char b) { return std::tolower(static_cast<unsigned char>(a)) == std::tolower(static_cast<unsigned char>(b)); };
        size_t     p = 0, t = 0, star = std::string::npos, mark = 0;
        while (t < text.size()) {
            if (p < pattern.size() && pattern[p] == '*') {
                star = p++;
                mark = t;
            } else if (p < pattern.size() && same(pattern[p], text[t])) {
                ++p;
                ++t;
            } else if (star != std::string::npos) {
                p = star + 1;
                t = ++mark;
            } else
                return false;
        }
        while (p < pattern.size() && pattern[p] == '*')
            ++p;
        return p == pattern.size();
    }

    const App* Options::appFor(const std::string& windowClass) const {
        const App* found = nullptr;
        for (const auto& a : apps) {
            if (globMatches(a.match, windowClass))
                found = &a;
        }
        return found;
    }

    const Palette& Options::paletteFor(const App* app) const {
        return palettes[app && app->look >= 0 ? app->look : look];
    }

    int Options::buttonsWidth() const {
        return button * 3 + gap * 2;
    }

    std::string jsonString(const std::string& text) {
        std::string out = "\"";
        for (const char c : text) {
            if (c == '"' || c == '\\')
                out += '\\';
            if (static_cast<unsigned char>(c) < 0x20)
                out += ' ';
            else
                out += c;
        }
        return out + "\"";
    }
}
