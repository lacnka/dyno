.pragma library
.import "../theme/ThemeTints.js" as ThemeTints
.import "HyprEval.js" as HyprEval
.import "Quote.js" as Quote

// Window options of Hyprland that Settings > Windows can set: what each one is
// called there, and how its real value and limits are read. Pure data and
// functions, unit-tested. The page draws its rows from this table, search
// lists them from it, and the Lua for Hyprland is written from it.
//
// Names, ranges and defaults come from Hyprland's source
// (src/config/values/ConfigValues.cpp). A range here is the widest one of the
// supported versions (0.55+); the running Hyprland's own limits are read with
// `hyprctl descriptions` and used for the sliders and for what is written.
//
//   key, hypr   the name in the settings file and in Hyprland
//   type        bool | int | real | choice (a text from `oneOf`) | text
//               (matching `pattern`) | colours (a gradient: { colours, angle },
//               the colours as ThemeTints.js texts) | colour (one such text)
//   part        this row is one part of a value that Hyprland keeps as one:
//               "x" / "y" of an offset, or the `sides` of a gap
//   since       the first Hyprland version with the option (none: 0.55 has it)
//   usual       where the slider ends unless the value is past it
//   section     where the row stands (SECTIONS); `adv`: folded away there
//   title, help, icon, unit, step, words (more words for the search)
//   percent     a 0..1 value shown as 0..100 %
//   notes       what is said under the title for each value (otherNote: any other)
//   choices     [[value, label], ...]; `needs`: { key: value or [values] }, the
//               row is off unless these options have these values
//   follows     what is shown while Hyprland has no value of its own here
//   gradientSince  before this version Hyprland takes one colour here

// "decoration:shadow:color" -> ["decoration", "shadow", "color"], and
// "general:col.active_border" -> ["general", "col", "active_border"].
function pathOf(hypr) {
    return String(hypr).replace(/-/g, "_").split(/[:.]/)
}

// The tabs that hold rows of this table, and their sections. A section with
// `needs` counts only while these options have these values.
var SECTIONS = [
    { id: "gaps", tab: "look", heading: "Space around windows", icon: "spacing" },
    { id: "shape", tab: "look", heading: "Edges and corners", icon: "size" },
    { id: "opacity", tab: "look", heading: "See-through windows", icon: "opacity" },
    { id: "dim", tab: "look", heading: "Dimmed windows", icon: "brightness" },

    { id: "borders", tab: "borders", heading: "Border colours", icon: "palette",
      note: "One colour or a gradient of up to ten. Theme colours change with your accent." },

    { id: "shadow", tab: "shadow", heading: "Shadow of app windows", icon: "shadow" },
    { id: "glow", tab: "shadow", heading: "Glow", icon: "sun", note: "A light along the inside of the window's edge." },
    { id: "wobble", tab: "shadow", heading: "Wobble and motion blur", icon: "wind", note: "While a window is moved or resized." },

    { id: "blur", tab: "blur", heading: "Blur", icon: "opacity" },
    { id: "blurlook", tab: "blur", heading: "Colour of the blur", icon: "palette" },
    { id: "blurkind", tab: "blur", heading: "Kind of glass", icon: "layers",
      note: "Moving kinds keep the graphics card busy." },
    { id: "blurwhere", tab: "blur", heading: "Where it is used", icon: "windows" },

    { id: "layout", tab: "layout", heading: "Tiling", icon: "layouts" },
    { id: "dwindle", tab: "layout", heading: "Dwindle layout", icon: "layouts", needs: { windowLayout: "dwindle" } },
    { id: "master", tab: "layout", heading: "Master layout", icon: "layouts", needs: { windowLayout: "master" } },
    { id: "scrolling", tab: "layout", heading: "Scrolling layout", icon: "scroll", needs: { windowLayout: "scrolling" } },
    { id: "single", tab: "layout", heading: "A window on its own", icon: "windows" },

    { id: "resize", tab: "moving", heading: "Resizing with the mouse", icon: "size" },
    { id: "snap", tab: "moving", heading: "Snapping", icon: "focus" },
    { id: "drag", tab: "moving", heading: "Dragging and floating", icon: "mouse" },

    { id: "focus", tab: "behaviour", heading: "Focus", icon: "focus" },
    { id: "fullscreen", tab: "behaviour", heading: "Fullscreen", icon: "display" },
    { id: "keys", tab: "behaviour", heading: "Moving with the keyboard", icon: "keyboard" },
    { id: "apps", tab: "behaviour", heading: "Apps", icon: "apps" },

    { id: "wsswitch", tab: "switching", heading: "Switching workspaces", icon: "swap" },
    { id: "scratchpad", tab: "switching", heading: "Scratchpad behaviour", icon: "layers",
      note: "A workspace that comes down over the others (Hyprland calls it special)." },

    { id: "group", tab: "groups", heading: "Window groups", icon: "layers",
      note: "A group holds several windows in one place, with a bar of tabs on top." },
    { id: "groupcolours", tab: "groups", heading: "Group border colours", icon: "palette" },
    { id: "groupbar", tab: "groups", heading: "Tab bar", icon: "windows" },
    { id: "grouptext", tab: "groups", heading: "Words on the tab bar", icon: "text" }
]

var LAYOUTS = [["dwindle", "Dwindle"], ["master", "Master"], ["scrolling", "Scrolling"], ["monocle", "Monocle"]]
var BLUR_KINDS = [[0, "Plain"], [1, "Frosted glass"], [2, "Ripple"], [3, "Drops"], [4, "Water"], [5, "Fluid jar"],
                  [6, "Prism"], [7, "Heat shimmer"], [8, "Acrylic"], [9, "Aurora"], [10, "Haze"]]

var ONSCREEN = [[0, "No"], [1, "Partly"], [2, "Wholly"]]

var ON_BLUR = { windowBlur: true }
var ON_SHADOW = { windowShadow: true }
var ON_GLOW = { windowGlow: true }
var ON_WOBBLE = { windowWobble: true }
var ON_BAR = { groupBar: true }
var ON_TITLES = { groupBar: true, groupTitles: true }

function kind(id) { return { windowBlur: true, blurKind: id } }

// The kinds that are made of the same bent glass.
var GLASS = kind([1, 3, 6, 7, 9])

var OPTIONS = [
    // ---- Look ----
    { key: "gapsIn", hypr: "general:gaps_in", type: "int", min: 0, max: 500, usual: 60, def: 5, section: "gaps",
      title: "Gaps between windows", icon: "windows", unit: " px", words: "gaps_in inner gap spacing tiling space" },
    { key: "gapsOut", hypr: "general:gaps_out", type: "int", min: 0, max: 500, usual: 100, def: 20, section: "gaps",
      title: "Gaps at the screen edge", icon: "spacing", unit: " px", words: "gaps_out outer gap margin edge spacing" },
    { key: "gapsInX", hypr: "general:gaps_in", part: "sides", sides: ["left", "right"], type: "int", min: 0, max: 500, usual: 60, def: 5, section: "gaps", adv: true,
      title: "Gap left and right of windows", icon: "windows", unit: " px", words: "gaps_in horizontal side inner" },
    { key: "gapsInY", hypr: "general:gaps_in", part: "sides", sides: ["top", "bottom"], type: "int", min: 0, max: 500, usual: 60, def: 5, section: "gaps", adv: true,
      title: "Gap above and below windows", icon: "windows", unit: " px", words: "gaps_in vertical inner" },
    { key: "gapsOutTop", hypr: "general:gaps_out", part: "sides", sides: ["top"], type: "int", min: 0, max: 500, usual: 200, def: 20, section: "gaps", adv: true,
      title: "Gap at the top edge", icon: "spacing", unit: " px", words: "gaps_out outer island room bar" },
    { key: "gapsOutBottom", hypr: "general:gaps_out", part: "sides", sides: ["bottom"], type: "int", min: 0, max: 500, usual: 200, def: 20, section: "gaps", adv: true,
      title: "Gap at the bottom edge", icon: "spacing", unit: " px", words: "gaps_out outer dock" },
    { key: "gapsOutLeft", hypr: "general:gaps_out", part: "sides", sides: ["left"], type: "int", min: 0, max: 500, usual: 200, def: 20, section: "gaps", adv: true,
      title: "Gap at the left edge", icon: "spacing", unit: " px", words: "gaps_out outer side" },
    { key: "gapsOutRight", hypr: "general:gaps_out", part: "sides", sides: ["right"], type: "int", min: 0, max: 500, usual: 200, def: 20, section: "gaps", adv: true,
      title: "Gap at the right edge", icon: "spacing", unit: " px", words: "gaps_out outer side" },
    { key: "gapsFloat", hypr: "general:float_gaps", type: "int", min: 0, max: 500, usual: 100, def: 0, section: "gaps", adv: true,
      title: "Floating windows keep off the edge", icon: "spacing", unit: " px", help: "The room a floating window leaves at the screen edge when it is moved there.", words: "float_gaps margin" },
    { key: "gapsWorkspaces", hypr: "general:gaps_workspaces", type: "int", min: 0, max: 100, def: 0, section: "gaps", adv: true,
      title: "Gap between workspaces", icon: "swap", unit: " px", help: "Seen while one workspace slides away and the next comes in.", words: "gaps_workspaces switch slide" },

    { key: "borderSize", hypr: "general:border_size", type: "int", min: 0, max: 20, def: 1, section: "shape",
      title: "Border width", icon: "size", unit: " px", words: "border_size window border thickness frame" },
    { key: "rounding", hypr: "decoration:rounding", type: "int", min: 0, max: 100, def: 0, section: "shape",
      title: "Rounded corners", icon: "windows", unit: " px", words: "rounding radius corner round window" },
    { key: "roundingPower", hypr: "decoration:rounding_power", type: "real", min: 1, max: 10, def: 2, step: 0.1, section: "shape",
      title: "Corner shape", icon: "windows", help: "1 is a cut corner, 2 a circle, 4 a squircle as on a phone, 10 nearly square.", words: "rounding_power squircle superellipse smooth curve" },
    { key: "borderPart", hypr: "decoration:border_part_of_window", type: "bool", def: true, section: "shape", adv: true,
      title: "The border counts as the window", icon: "size", help: "Off: the rounding and see-through settings leave the border alone.", words: "border_part_of_window" },

    { key: "activeOpacity", hypr: "decoration:active_opacity", type: "real", min: 0.1, max: 1, def: 1, step: 0.01, percent: true, section: "opacity",
      title: "Opacity of the focused window", icon: "eye", words: "active opacity transparent see-through alpha" },
    { key: "inactiveOpacity", hypr: "decoration:inactive_opacity", type: "real", min: 0.1, max: 1, def: 1, step: 0.01, percent: true, section: "opacity",
      title: "Opacity of windows without focus", icon: "eye", help: "Lower makes windows you are not using see-through.", words: "inactive opacity transparent unfocused see-through" },
    { key: "fullscreenOpacity", hypr: "decoration:fullscreen_opacity", type: "real", min: 0.1, max: 1, def: 1, step: 0.01, percent: true, section: "opacity",
      title: "Opacity of a fullscreen window", icon: "display", words: "fullscreen opacity transparent see-through" },

    { key: "dimInactive", hypr: "decoration:dim_inactive", type: "bool", def: false, section: "dim",
      title: "Dim windows without focus", icon: "brightness", help: "Makes windows you are not using darker.", words: "dim inactive unfocused darker" },
    { key: "dimStrength", hypr: "decoration:dim_strength", type: "real", min: 0, max: 1, def: 0.5, step: 0.01, percent: true, section: "dim", needs: { dimInactive: true },
      title: "Dimming", icon: "moon", words: "dim strength amount inactive" },
    { key: "dimModal", hypr: "decoration:dim_modal", type: "bool", def: true, section: "dim", adv: true,
      title: "Dim the window behind a dialog", icon: "layers", words: "dim_modal popup parent question" },
    { key: "dimSpecial", hypr: "decoration:dim_special", type: "real", min: 0, max: 1, def: 0.2, step: 0.01, percent: true, section: "scratchpad",
      title: "Dimming behind the scratchpad", icon: "moon", words: "dim_special special workspace darker" },
    { key: "dimAround", hypr: "decoration:dim_around", type: "real", min: 0, max: 1, def: 0.4, step: 0.01, percent: true, section: "dim", adv: true,
      title: "Dimming around chosen windows", icon: "moon", help: "How dark the rest of the screen gets for a window rule or panel with \"Dim everything around it\".", words: "dim_around rule spotlight" },

    // ---- Borders ----
    { key: "borderActive", hypr: "general:col.active_border", type: "colours", def: { colours: ["#FFFFFF"], angle: 0 }, section: "borders",
      title: "Border of the focused window", words: "active border color colour accent focused gradient rainbow frame" },
    { key: "borderInactive", hypr: "general:col.inactive_border", type: "colours", def: { colours: ["#444444"], angle: 0 }, section: "borders",
      title: "Border of windows without focus", words: "inactive border color colour unfocused gradient frame" },
    { key: "borderLockedActive", hypr: "general:col.nogroup_border_active", type: "colours", def: { colours: ["#FF00FF"], angle: 0 }, section: "borders", adv: true,
      title: "Focused window that cannot be grouped", words: "nogroup border active color colour" },
    { key: "borderLockedInactive", hypr: "general:col.nogroup_border", type: "colours", def: { colours: ["#FFAAFF"], angle: 0 }, section: "borders", adv: true,
      title: "Other windows that cannot be grouped", words: "nogroup border inactive color colour" },

    // ---- Shadow, glow, wobble ----
    { key: "windowShadow", hypr: "decoration:shadow:enabled", type: "bool", def: true, section: "shadow",
      title: "Window shadows", icon: "shadow", words: "drop shadow window app enable" },
    { key: "shadowColours", hypr: "decoration:shadow:color", type: "colours", def: { colours: ["#1A1A1A/93"], angle: 0 }, section: "shadow", needs: ON_SHADOW, gradientSince: "0.56", shell: true, tint: true,
      title: "Window shadow colour", words: "shadow color tint tinted coloured black theme accent app" },
    { key: "shadowColoursInactive", hypr: "decoration:shadow:color_inactive", type: "colours", def: { colours: ["#FFFFFF"], angle: 0 }, section: "shadow", needs: ON_SHADOW, gradientSince: "0.56", follows: "shadowColours", shell: true, tint: true,
      title: "Shadow of windows without focus", help: "Follows the colour above until you choose one.", words: "shadow color inactive tint unfocused" },
    { key: "shadowRange", hypr: "decoration:shadow:range", type: "int", min: 0, max: 100, def: 4, section: "shadow", needs: ON_SHADOW,
      title: "Shadow size", icon: "size", unit: " px", words: "shadow range radius soft big" },
    { key: "shadowPower", hypr: "decoration:shadow:render_power", type: "int", min: 1, max: 4, def: 3, section: "shadow", needs: ON_SHADOW,
      title: "Shadow fall-off", icon: "shadow", help: "1 fades slowly and looks strong, 4 fades fast and looks light.", words: "shadow render_power falloff strength" },
    { key: "shadowX", hypr: "decoration:shadow:offset", part: "x", type: "int", min: -100, max: 100, usual: 40, def: 0, section: "shadow", needs: ON_SHADOW,
      title: "Shadow to the side", icon: "swap", unit: " px", help: "Below 0 is left, above 0 is right.", words: "shadow offset x horizontal move" },
    { key: "shadowY", hypr: "decoration:shadow:offset", part: "y", type: "int", min: -100, max: 100, usual: 40, def: 0, section: "shadow", needs: ON_SHADOW,
      title: "Shadow up or down", icon: "arrow-down", unit: " px", help: "Below 0 is up, above 0 is down.", words: "shadow offset y vertical move" },
    { key: "shadowScale", hypr: "decoration:shadow:scale", type: "real", min: 0.01, max: 2, def: 1, step: 0.01, percent: true, section: "shadow", needs: ON_SHADOW, adv: true,
      title: "Shadow scale", icon: "size", help: "Smaller than the window makes it look higher above the desktop.", words: "shadow scale smaller bigger lift" },
    { key: "shadowSharp", hypr: "decoration:shadow:sharp", type: "bool", def: false, section: "shadow", needs: ON_SHADOW, adv: true,
      title: "Sharp shadow", icon: "shadow", help: "A hard edge instead of a soft one, as in retro and brutalist styles.", words: "shadow sharp hard solid retro" },

    { key: "windowGlow", hypr: "decoration:glow:enabled", type: "bool", def: false, section: "glow",
      title: "Window glow", icon: "sun", words: "glow inner light neon enable" },
    { key: "glowColours", hypr: "decoration:glow:color", type: "colours", def: { colours: ["#33CCFF/93"], angle: 0 }, section: "glow", needs: ON_GLOW, gradientSince: "0.56", tint: true,
      title: "Glow colour", words: "glow color tint theme accent neon" },
    { key: "glowColoursInactive", hypr: "decoration:glow:color_inactive", type: "colours", def: { colours: ["#FFFFFF"], angle: 0 }, section: "glow", needs: ON_GLOW, gradientSince: "0.56", follows: "glowColours", tint: true,
      title: "Glow of windows without focus", help: "Follows the colour above until you choose one.", words: "glow color inactive unfocused" },
    { key: "glowRange", hypr: "decoration:glow:range", type: "int", min: 0, max: 100, def: 10, section: "glow", needs: ON_GLOW,
      title: "Glow size", icon: "size", unit: " px", words: "glow range radius" },
    { key: "glowPower", hypr: "decoration:glow:render_power", type: "int", min: 1, max: 4, def: 3, section: "glow", needs: ON_GLOW,
      title: "Glow fall-off", icon: "sun", help: "1 fades slowly and looks strong, 4 fades fast and looks light.", words: "glow render_power falloff strength" },

    { key: "windowWobble", hypr: "decoration:wobble:enabled", since: "0.57", type: "bool", def: false, section: "wobble",
      title: "Wobbly windows", icon: "wind", help: "Windows bend like jelly while you move them.", words: "wobble jelly wobbly compiz elastic" },
    { key: "wobbleIntensity", hypr: "decoration:wobble:intensity", since: "0.57", type: "real", min: 0, max: 2, def: 0.2, step: 0.05, section: "wobble", needs: ON_WOBBLE,
      title: "Wobble strength", icon: "wind", words: "wobble intensity amount" },
    { key: "wobbleStiffness", hypr: "decoration:wobble:stiffness", since: "0.57", type: "real", min: 1, max: 1000, usual: 600, def: 200, step: 5, section: "wobble", needs: ON_WOBBLE, adv: true,
      title: "Wobble stiffness", icon: "bolt", help: "Higher springs back faster.", words: "wobble stiffness spring" },
    { key: "wobbleDamping", hypr: "decoration:wobble:damping", since: "0.57", type: "real", min: 0.5, max: 1000, usual: 60, def: 12, step: 0.5, section: "wobble", needs: ON_WOBBLE, adv: true,
      title: "Wobble damping", icon: "bolt", help: "Higher stops the wobble sooner.", words: "wobble damping spring" },
    { key: "wobbleMass", hypr: "decoration:wobble:mass", since: "0.57", type: "real", min: 0.1, max: 1000, usual: 10, def: 1, step: 0.1, section: "wobble", needs: ON_WOBBLE, adv: true,
      title: "Wobble weight", icon: "bolt", help: "Higher makes windows feel heavier.", words: "wobble mass spring" },
    { key: "wobbleMesh", hypr: "decoration:wobble:mesh", since: "0.57", type: "int", min: 2, max: 32, def: 12, section: "wobble", needs: ON_WOBBLE, adv: true,
      title: "Wobble detail", icon: "layers", help: "Points along each edge that can bend.", words: "wobble mesh vertices" },
    { key: "motionBlur", hypr: "decoration:motion_blur:enabled", since: "0.56", type: "bool", def: false, section: "wobble",
      title: "Motion blur", icon: "speed", help: "Moving windows leave a soft trail.", words: "motion_blur trail move resize" },
    { key: "motionBlurSamples", hypr: "decoration:motion_blur:samples", since: "0.56", type: "int", min: 1, max: 64, def: 7, section: "wobble", needs: { motionBlur: true }, adv: true,
      title: "Motion blur smoothness", icon: "speed", help: "More pictures in the trail look smoother and cost more.", words: "motion_blur samples quality" },

    // ---- Blur ----
    { key: "windowBlur", hypr: "decoration:blur:enabled", type: "bool", def: true, section: "blur",
      title: "Blur behind windows", icon: "opacity", help: "Only seen through windows that are see-through. Off is lighter on the graphics card.", words: "blur transparent glass frosted window" },
    { key: "blurSize", hypr: "decoration:blur:size", type: "int", min: 0, max: 100, usual: 30, def: 8, section: "blur", needs: ON_BLUR,
      title: "Blur size", icon: "size", words: "blur distance radius strength" },
    { key: "blurPasses", hypr: "decoration:blur:passes", type: "int", min: 0, max: 10, usual: 6, def: 1, section: "blur", needs: ON_BLUR,
      title: "Blur passes", icon: "repeat", help: "More passes are smoother and stronger, and cost more.", words: "blur passes quality smooth" },
    { key: "blurXray", hypr: "decoration:blur:xray", type: "bool", def: false, section: "blur", needs: ON_BLUR,
      title: "Floating windows show the wallpaper", icon: "eye", help: "Their blur looks through the tiled windows below. Lighter on the graphics card too.", words: "blur xray x-ray floating" },
    { key: "blurIgnoreOpacity", hypr: "decoration:blur:ignore_opacity", type: "bool", def: true, section: "blur", needs: ON_BLUR, adv: true,
      title: "Full blur on faint windows", icon: "opacity", help: "The blur stays strong when the window itself is made see-through.", words: "blur ignore_opacity" },
    { key: "blurProportional", hypr: "decoration:blur:proportional", since: "0.57", type: "bool", def: false, section: "blur", needs: ON_BLUR, adv: true,
      title: "Less blur where a window is clearer", icon: "opacity", words: "blur proportional opacity" },
    { key: "blurOptimise", hypr: "decoration:blur:new_optimizations", type: "bool", def: true, section: "blur", needs: ON_BLUR, adv: true,
      title: "Save work on blur", icon: "leaf", help: "Leave this on unless the blur looks wrong.", words: "blur new_optimizations performance optimise optimize" },

    { key: "blurNoise", hypr: "decoration:blur:noise", type: "real", min: 0, max: 1, def: 0.0117, step: 0.005, percent: true, decimals: 1, section: "blurlook", needs: ON_BLUR,
      title: "Grain", icon: "symbols", words: "blur noise texture frosted" },
    { key: "blurContrast", hypr: "decoration:blur:contrast", type: "real", min: 0, max: 2, def: 0.8916, step: 0.01, percent: true, section: "blurlook", needs: ON_BLUR,
      title: "Blur contrast", icon: "appearance", words: "blur contrast" },
    { key: "blurBrightness", hypr: "decoration:blur:brightness", type: "real", min: 0, max: 2, def: 1, step: 0.01, percent: true, section: "blurlook", needs: ON_BLUR,
      title: "Light of the blur", icon: "brightness", words: "blur darker lighter" },
    { key: "blurVibrancy", hypr: "decoration:blur:vibrancy", type: "real", min: 0, max: 1, def: 0.1696, step: 0.01, percent: true, section: "blurlook", needs: ON_BLUR,
      title: "Vivid colours", icon: "palette", help: "Makes the colours behind the glass stronger, as on macOS.", words: "blur vibrancy saturation" },
    { key: "blurVibrancyDark", hypr: "decoration:blur:vibrancy_darkness", type: "real", min: 0, max: 1, def: 0, step: 0.01, percent: true, section: "blurlook", needs: ON_BLUR, adv: true,
      title: "Vivid colours in dark places", icon: "palette", words: "blur vibrancy_darkness saturation" },

    { key: "blurKind", hypr: "decoration:blur:variant", since: "0.57", type: "int", min: 0, max: 10, def: 0, choices: BLUR_KINDS, section: "blurkind", needs: ON_BLUR,
      title: "Glass", icon: "layers", words: "blur variant frost ripple drops water fluid jar prism heat shimmer acrylic aurora haze liquid" },
    { key: "glassRefraction", hypr: "decoration:blur:glass:refraction", since: "0.57", type: "real", min: 0, max: 20, def: 20, step: 0.5, section: "blurkind", needs: GLASS, adv: true,
      title: "Glass bending", icon: "layers", words: "blur glass refraction frost prism" },
    { key: "glassRoughness", hypr: "decoration:blur:glass:roughness", since: "0.57", type: "real", min: 0, max: 1, def: 1, step: 0.05, percent: true, section: "blurkind", needs: GLASS, adv: true,
      title: "Glass roughness", icon: "layers", words: "blur glass roughness frost prism" },
    { key: "glassSize", hypr: "decoration:blur:glass:size", since: "0.57", type: "real", min: 4, max: 512, usual: 200, def: 40, step: 2, section: "blurkind", needs: GLASS, adv: true,
      title: "Glass pattern size", icon: "size", unit: " px", words: "blur glass size frost prism" },
    { key: "acrylicTint", hypr: "decoration:blur:acrylic:tint", since: "0.57", type: "colour", def: "#EEF5FF/8", section: "blurkind", needs: kind(8), adv: true,
      title: "Acrylic tint", words: "blur acrylic color colour" },
    { key: "acrylicClarity", hypr: "decoration:blur:acrylic:clarity", since: "0.57", type: "real", min: 0, max: 1, def: 0.82, step: 0.01, percent: true, section: "blurkind", needs: kind(8), adv: true,
      title: "Acrylic clarity", icon: "eye", words: "blur acrylic clear" },
    { key: "acrylicRefraction", hypr: "decoration:blur:acrylic:refraction", since: "0.57", type: "real", min: 0, max: 48, def: 24, step: 0.5, section: "blurkind", needs: kind(8), adv: true,
      title: "Acrylic edge bending", icon: "layers", words: "blur acrylic refraction liquid glass" },
    { key: "acrylicBulb", hypr: "decoration:blur:acrylic:bulb", since: "0.57", type: "real", min: 4, max: 256, def: 48, step: 2, section: "blurkind", needs: kind(8), adv: true,
      title: "Acrylic edge width", icon: "size", unit: " px", words: "blur acrylic bulb rim" },
    { key: "acrylicAberration", hypr: "decoration:blur:acrylic:aberration", since: "0.57", type: "real", min: 0, max: 0.25, def: 0.025, step: 0.005, percent: true, decimals: 1, section: "blurkind", needs: kind(8), adv: true,
      title: "Acrylic colour fringe", icon: "palette", words: "blur acrylic chromatic aberration rainbow" },
    { key: "auroraColour1", hypr: "decoration:blur:aurora:color1", since: "0.57", type: "colour", def: "#F0A0FF/16", section: "blurkind", needs: kind(9), adv: true,
      title: "First aurora colour", words: "blur aurora color colour" },
    { key: "auroraColour2", hypr: "decoration:blur:aurora:color2", since: "0.57", type: "colour", def: "#4DFFFF/48", section: "blurkind", needs: kind(9), adv: true,
      title: "Second aurora colour", words: "blur aurora color colour" },
    { key: "auroraIntensity", hypr: "decoration:blur:aurora:intensity", since: "0.57", type: "real", min: 0, max: 1, def: 0.35, step: 0.01, percent: true, section: "blurkind", needs: kind(9), adv: true,
      title: "Aurora strength", icon: "opacity", words: "blur aurora intensity" },
    { key: "auroraSpeed", hypr: "decoration:blur:aurora:speed", since: "0.57", type: "real", min: 0, max: 10, def: 1, step: 0.1, section: "blurkind", needs: kind(9), adv: true,
      title: "Aurora speed", icon: "speed", words: "blur aurora animation" },
    { key: "hazeIntensity", hypr: "decoration:blur:haze:intensity", since: "0.57", type: "real", min: 0, max: 1, def: 0.35, step: 0.01, percent: true, section: "blurkind", needs: kind(10), adv: true,
      title: "Haze strength", icon: "opacity", words: "blur haze intensity" },
    { key: "hazeIridescence", hypr: "decoration:blur:haze:iridescence", since: "0.57", type: "real", min: 0, max: 1, def: 0.7, step: 0.01, percent: true, section: "blurkind", needs: kind(10), adv: true,
      title: "Haze rainbow", icon: "palette", words: "blur haze iridescence pearl" },
    { key: "dropsSpeed", hypr: "decoration:blur:drops:speed", since: "0.57", type: "real", min: 0, max: 10, def: 3, step: 0.1, section: "blurkind", needs: kind(3), adv: true,
      title: "Drops speed", icon: "speed", words: "blur drops rain animation" },
    { key: "shimmerSpeed", hypr: "decoration:blur:heat_shimmer:speed", since: "0.57", type: "real", min: 0, max: 10, def: 1, step: 0.1, section: "blurkind", needs: kind(7), adv: true,
      title: "Heat shimmer speed", icon: "speed", words: "blur heat_shimmer animation" },
    { key: "rippleStrength", hypr: "decoration:blur:ripple:strength", since: "0.57", type: "real", min: 0, max: 32, def: 30, step: 1, section: "blurkind", needs: kind(2), adv: true,
      title: "Ripple strength", icon: "opacity", words: "blur ripple" },
    { key: "rippleRadius", hypr: "decoration:blur:ripple:radius", since: "0.57", type: "real", min: 1, max: 1000, def: 400, step: 10, section: "blurkind", needs: kind(2), adv: true,
      title: "Ripple reach", icon: "size", unit: " px", words: "blur ripple radius" },
    { key: "rippleWidth", hypr: "decoration:blur:ripple:width", since: "0.57", type: "real", min: 1, max: 200, def: 32, step: 1, section: "blurkind", needs: kind(2), adv: true,
      title: "Ripple width", icon: "size", unit: " px", words: "blur ripple" },
    { key: "rippleDuration", hypr: "decoration:blur:ripple:duration", since: "0.57", type: "real", min: 0.05, max: 5, def: 0.45, step: 0.05, decimals: 2, section: "blurkind", needs: kind(2), adv: true,
      title: "Ripple time", icon: "timer", unit: " s", words: "blur ripple duration" },
    { key: "waterStrength", hypr: "decoration:blur:water:strength", since: "0.57", type: "real", min: 0, max: 32, def: 32, step: 1, section: "blurkind", needs: kind(4), adv: true,
      title: "Water waves", icon: "opacity", words: "blur water strength" },
    { key: "waterRadius", hypr: "decoration:blur:water:radius", since: "0.57", type: "real", min: 1, max: 1000, usual: 200, def: 20, step: 1, section: "blurkind", needs: kind(4), adv: true,
      title: "Water wave size", icon: "size", unit: " px", words: "blur water radius" },
    { key: "waterSpeed", hypr: "decoration:blur:water:speed", since: "0.57", type: "real", min: 0, max: 10, def: 0.76, step: 0.02, decimals: 2, section: "blurkind", needs: kind(4), adv: true,
      title: "Water speed", icon: "speed", words: "blur water" },
    { key: "waterDamping", hypr: "decoration:blur:water:damping", since: "0.57", type: "real", min: 0, max: 1, def: 0.95, step: 0.01, percent: true, section: "blurkind", needs: kind(4), adv: true,
      title: "How long waves last", icon: "bolt", words: "blur water damping" },
    { key: "waterDuration", hypr: "decoration:blur:water:duration", since: "0.57", type: "real", min: 0.5, max: 60, def: 12, step: 0.5, section: "blurkind", needs: kind(4), adv: true,
      title: "Water time", icon: "timer", unit: " s", words: "blur water duration" },
    { key: "jarColour", hypr: "decoration:blur:fluid_jar:color", since: "0.57", type: "colour", def: "#3399FF/80", section: "blurkind", needs: kind(5), adv: true,
      title: "Fluid colour", words: "blur fluid_jar color colour liquid" },
    { key: "jarFill", hypr: "decoration:blur:fluid_jar:fill_amount", since: "0.57", type: "real", min: 0, max: 1, def: 0.5, step: 0.01, percent: true, section: "blurkind", needs: kind(5), adv: true,
      title: "Fluid level", icon: "size", words: "blur fluid_jar fill amount liquid" },
    { key: "jarSpeed", hypr: "decoration:blur:fluid_jar:speed", since: "0.57", type: "real", min: 0, max: 10, def: 3.7, step: 0.1, section: "blurkind", needs: kind(5), adv: true,
      title: "Fluid speed", icon: "speed", words: "blur fluid_jar liquid" },
    { key: "jarTurbulence", hypr: "decoration:blur:fluid_jar:turbulence", since: "0.57", type: "real", min: 0, max: 5, def: 1.2, step: 0.1, section: "blurkind", needs: kind(5), adv: true,
      title: "Fluid turbulence", icon: "wind", words: "blur fluid_jar waves liquid" },
    { key: "jarMass", hypr: "decoration:blur:fluid_jar:mass", since: "0.57", type: "real", min: 0.1, max: 10, def: 1.4, step: 0.1, section: "blurkind", needs: kind(5), adv: true,
      title: "Fluid weight", icon: "bolt", words: "blur fluid_jar mass liquid" },
    { key: "jarDistortion", hypr: "decoration:blur:fluid_jar:distortion", since: "0.57", type: "real", min: 0, max: 10, def: 8, step: 0.5, section: "blurkind", needs: kind(5), adv: true,
      title: "Fluid bending", icon: "layers", words: "blur fluid_jar distortion refraction liquid" },
    { key: "jarPrecision", hypr: "decoration:blur:fluid_jar:precision", since: "0.57", type: "real", min: 0.5, max: 8, def: 2, step: 0.5, section: "blurkind", needs: kind(5), adv: true,
      title: "Fluid detail", icon: "layers", help: "Higher is finer and costs more.", words: "blur fluid_jar precision quality liquid" },

    { key: "blurPopups", hypr: "decoration:blur:popups", type: "bool", def: false, section: "blurwhere", needs: ON_BLUR,
      title: "Blur menus and popups of apps", icon: "popups", help: "For example a right-click menu.", words: "blur popups context menu" },
    { key: "blurSpecial", hypr: "decoration:blur:special", type: "bool", def: false, section: "scratchpad", needs: ON_BLUR,
      title: "Blur behind the scratchpad", icon: "layers", help: "Blurs the whole workspace behind it. Costs more.", words: "blur special workspace scratchpad" },
    { key: "blurInput", hypr: "decoration:blur:input_methods", type: "bool", def: false, section: "blurwhere", needs: ON_BLUR,
      title: "Blur the input method window", icon: "input-method", help: "The list of characters of fcitx5 and similar.", words: "blur input_methods fcitx candidate" },
    { key: "blurPopupsAlpha", hypr: "decoration:blur:popups_ignorealpha", type: "real", min: 0, max: 1, def: 0.2, step: 0.01, percent: true, section: "blurwhere", needs: { windowBlur: true, blurPopups: true }, adv: true,
      title: "Leave out faint parts of menus", icon: "opacity", help: "No blur where a menu is less opaque than this, for example its shadow.", words: "blur popups ignorealpha ignore alpha" },
    { key: "blurInputAlpha", hypr: "decoration:blur:input_methods_ignorealpha", type: "real", min: 0, max: 1, def: 0.2, step: 0.01, percent: true, section: "blurwhere", needs: { windowBlur: true, blurInput: true }, adv: true,
      title: "Leave out faint parts of the input method", icon: "opacity", words: "blur input_methods ignorealpha ignore alpha" },
    // ---- Layout ----
    // A layout Hyprland uses that is not in the list (a Lua one) is shown by its name.
    { key: "windowLayout", hypr: "general:layout", type: "choice", oneOf: ["dwindle", "master", "scrolling", "monocle"], other: true, def: "dwindle", choices: LAYOUTS, section: "layout",
      title: "Layout", icon: "windows", otherNote: "A layout from your own Hyprland config.", notes: {
          dwindle: "Dwindle: each new window splits the space of the focused one.",
          master: "Master: one big window, the others stacked beside it.",
          scrolling: "Scrolling: windows stand in columns on a long strip that scrolls sideways.",
          monocle: "Monocle: every window fills the screen, one behind the other."
      }, words: "tiling dwindle master scrolling monocle layout" },

    { key: "dwindlePreserveSplit", hypr: "dwindle:preserve_split", type: "bool", def: false, section: "dwindle",
      title: "Keep the split direction", icon: "windows", help: "A split stays side by side or stacked even when the window changes size.", words: "preserve split dwindle" },
    { key: "dwindleSmartSplit", hypr: "dwindle:smart_split", type: "bool", def: false, section: "dwindle",
      title: "Split where the mouse is", icon: "cursor", help: "A new window opens on the side of the focused window the pointer is on.", words: "smart split dwindle pointer" },
    { key: "dwindleForceSplit", hypr: "dwindle:force_split", type: "int", min: 0, max: 2, def: 0, choices: [[0, "Where the mouse is"], [1, "Left or top"], [2, "Right or bottom"]], section: "dwindle",
      title: "New windows open", icon: "windows", words: "force split dwindle new window side" },
    { key: "dwindleRatio", hypr: "dwindle:default_split_ratio", type: "real", min: 0.1, max: 1.9, def: 1, step: 0.05, decimals: 2, section: "dwindle",
      title: "Share of a new split", icon: "size", help: "1 gives both windows the same room, more gives the first one more.", words: "default_split_ratio dwindle size golden ratio" },
    { key: "dwindleBias", hypr: "dwindle:split_bias", type: "int", min: 0, max: 1, def: 0, choices: [[0, "Left or top window"], [1, "Focused window"]], section: "dwindle", adv: true,
      title: "Who gets that share", icon: "size", words: "split_bias dwindle" },
    { key: "dwindleWidthMultiplier", hypr: "dwindle:split_width_multiplier", type: "real", min: 0.1, max: 3, def: 1, step: 0.05, decimals: 2, section: "dwindle", adv: true,
      title: "Prefer side by side", icon: "display", help: "Higher splits top and bottom sooner, lower side by side sooner. For very wide screens try 0.5.", words: "split_width_multiplier dwindle ultrawide" },
    { key: "dwindleActiveSplit", hypr: "dwindle:use_active_for_splits", type: "bool", def: true, section: "dwindle", adv: true,
      title: "Split the focused window", icon: "focus", help: "Off: split the window under the mouse.", words: "use_active_for_splits dwindle" },
    { key: "dwindleKeepPreselect", hypr: "dwindle:permanent_direction_override", type: "bool", def: false, section: "dwindle", adv: true,
      title: "Keep a chosen split side", icon: "arrow-right", help: "A side chosen with the shortcut \"Next window opens …\" stays for every new window.", words: "permanent_direction_override preselect dwindle" },
    { key: "dwindleSmartResize", hypr: "dwindle:smart_resizing", type: "bool", def: true, section: "dwindle", adv: true,
      title: "Resize from the nearest corner in Dwindle", icon: "size", words: "smart_resizing dwindle mouse" },
    { key: "dwindlePreciseMove", hypr: "dwindle:precise_mouse_move", type: "bool", def: false, section: "dwindle", adv: true,
      title: "Drop a dragged window exactly", icon: "mouse", help: "It lands on the side of the window the pointer is on.", words: "precise_mouse_move dwindle drag drop" },
    { key: "dwindleSpecialScale", hypr: "dwindle:special_scale_factor", type: "real", min: 0.1, max: 1, def: 1, step: 0.01, percent: true, section: "scratchpad", adv: true, needs: { windowLayout: "dwindle" },
      title: "Scratchpad size in Dwindle", icon: "size", words: "special_scale_factor dwindle special workspace" },

    { key: "masterOrientation", hypr: "master:orientation", type: "choice", oneOf: ["left", "right", "top", "bottom", "center"], def: "left", choices: [["left", "Left"], ["right", "Right"], ["top", "Top"], ["bottom", "Bottom"], ["center", "Centre"]], section: "master",
      title: "Big window side", icon: "windows", words: "master orientation left right top bottom centre center" },
    { key: "masterSize", hypr: "master:mfact", type: "real", min: 0.05, max: 0.95, def: 0.55, step: 0.01, percent: true, section: "master",
      title: "Big window size", icon: "size", words: "master mfact size ratio" },
    { key: "masterNewStatus", hypr: "master:new_status", type: "choice", oneOf: ["master", "slave", "inherit"], def: "slave", choices: [["slave", "One of the stack"], ["master", "The big window"], ["inherit", "Like the focused one"]], section: "master",
      title: "A new window becomes", icon: "windows", words: "master new status stack slave" },
    { key: "masterNewOnTop", hypr: "master:new_on_top", type: "bool", def: false, section: "master",
      title: "New windows go on top of the stack", icon: "arrow-up", words: "new_on_top master stack" },
    { key: "masterNewOnActive", hypr: "master:new_on_active", type: "choice", oneOf: ["none", "before", "after"], def: "none", choices: [["none", "At the end of the stack"], ["before", "Before it"], ["after", "After it"]], section: "master", adv: true,
      title: "Next to the focused window", icon: "windows", help: "Where a new window goes when the stack is in use.", words: "new_on_active master before after" },
    { key: "masterSmallSplit", hypr: "master:allow_small_split", type: "bool", def: false, section: "master", adv: true,
      title: "More than one big window side by side", icon: "windows", words: "allow_small_split master" },
    { key: "masterCenterCount", hypr: "master:slave_count_for_center_master", type: "int", min: 0, max: 10, def: 2, section: "master", needs: { masterOrientation: "center" }, adv: true,
      title: "Centre it from this many others", icon: "symbols", help: "With fewer windows in the stack the big window goes to the side below.", words: "slave_count_for_center_master master center" },
    { key: "masterCenterFallback", hypr: "master:center_master_fallback", type: "choice", oneOf: ["left", "right", "top", "bottom"], def: "left", choices: [["left", "Left"], ["right", "Right"], ["top", "Top"], ["bottom", "Bottom"]], section: "master", needs: { masterOrientation: "center" }, adv: true,
      title: "Side while it is not centred", icon: "windows", words: "center_master_fallback master" },
    { key: "masterCenterIgnore", hypr: "master:center_ignores_reserved", type: "bool", def: false, section: "master", needs: { masterOrientation: "center" }, adv: true,
      title: "Centre on the whole screen", icon: "display", help: "Also under bars and docks.", words: "center_ignores_reserved master" },
    { key: "masterKeepPlace", hypr: "master:always_keep_position", type: "bool", def: false, section: "master", adv: true,
      title: "Keep the big window's side when it is alone", icon: "windows", words: "always_keep_position master" },
    { key: "masterFocusOnClose", hypr: "master:focus_master_on_close", since: "0.56", type: "bool", def: false, section: "master", adv: true,
      title: "Focus the big window after closing one", icon: "focus", words: "focus_master_on_close master" },
    { key: "masterDropAtCursor", hypr: "master:drop_at_cursor", type: "bool", def: true, section: "master", adv: true,
      title: "Drop a dragged window at the pointer", icon: "mouse", words: "drop_at_cursor master drag" },
    { key: "masterSmartResize", hypr: "master:smart_resizing", type: "bool", def: true, section: "master", adv: true,
      title: "Resize from the nearest corner in Master", icon: "size", words: "smart_resizing master mouse" },
    { key: "masterSpecialScale", hypr: "master:special_scale_factor", type: "real", min: 0.1, max: 1, def: 1, step: 0.01, percent: true, section: "scratchpad", adv: true, needs: { windowLayout: "master" },
      title: "Scratchpad size in Master", icon: "size", words: "special_scale_factor master special workspace" },

    { key: "scrollColumnWidth", hypr: "scrolling:column_width", type: "real", min: 0.1, max: 1, def: 0.5, step: 0.01, percent: true, section: "scrolling",
      title: "Column width", icon: "size", words: "column_width scrolling niri" },
    { key: "scrollDirection", hypr: "scrolling:direction", type: "choice", oneOf: ["right", "left", "down", "up"], def: "right", choices: [["right", "To the right"], ["left", "To the left"], ["down", "Down"], ["up", "Up"]], section: "scrolling",
      title: "New columns go", icon: "arrow-right", words: "scrolling direction" },
    { key: "scrollFit", hypr: "scrolling:focus_fit_method", type: "int", min: 0, max: 1, def: 1, choices: [[0, "In the centre"], [1, "Just into view"]], section: "scrolling",
      title: "A focused column moves", icon: "focus", words: "focus_fit_method scrolling center" },
    { key: "scrollFullscreenOne", hypr: "scrolling:fullscreen_on_one_column", type: "bool", def: true, section: "scrolling",
      title: "One column fills the screen", icon: "display", words: "fullscreen_on_one_column scrolling single" },
    { key: "scrollFollow", hypr: "scrolling:follow_focus", type: "int", min: 0, max: 2, def: 1, choices: [[0, "Never"], [1, "Yes, and on every click"], [2, "Yes"]], section: "scrolling", adv: true,
      title: "Scroll to the focused window", icon: "scroll", words: "follow_focus scrolling" },
    { key: "scrollFollowVisible", hypr: "scrolling:follow_min_visible", type: "real", min: 0, max: 1, def: 0.4, step: 0.01, percent: true, section: "scrolling", adv: true,
      title: "Only when this much is seen", icon: "eye", help: "A window that shows less than this does not take the focus from the mouse.", words: "follow_min_visible scrolling" },
    { key: "scrollWidths", hypr: "scrolling:explicit_column_widths", type: "text", pattern: "^(0?\\.[0-9]{1,4}|1(\\.0+)?)(, ?(0?\\.[0-9]{1,4}|1(\\.0+)?)){0,9}$", maxLength: 80, def: "0.333, 0.5, 0.667, 1.0", section: "scrolling", adv: true,
      title: "Widths of the column shortcut", icon: "size", help: "The shortcut \"Next column width\" goes through these, as parts of the screen.", placeholder: "0.333, 0.5, 0.667, 1.0", problem: "Numbers from 0.1 to 1, with commas between them.", words: "explicit_column_widths scrolling colresize" },
    { key: "scrollWrapFocus", hypr: "scrolling:wrap_focus", type: "bool", def: true, section: "scrolling", adv: true,
      title: "Focus goes round from the last column", icon: "repeat", words: "wrap_focus scrolling" },
    { key: "scrollWrapSwap", hypr: "scrolling:wrap_swapcol", type: "bool", def: true, section: "scrolling", adv: true,
      title: "Moving a column goes round too", icon: "repeat", words: "wrap_swapcol scrolling" },

    { key: "singleRatioW", hypr: "layout:single_window_aspect_ratio", part: "x", type: "int", min: 0, max: 32, def: 0, section: "single",
      title: "Shape: width", icon: "display", help: "A single tiled window keeps this shape, for example 16 to 9. 0 fills the screen.", words: "single_window_aspect_ratio ultrawide alone width" },
    { key: "singleRatioH", hypr: "layout:single_window_aspect_ratio", part: "y", type: "int", min: 0, max: 32, def: 0, section: "single",
      title: "Shape: height", icon: "display", words: "single_window_aspect_ratio ultrawide alone height" },
    { key: "singleTolerance", hypr: "layout:single_window_aspect_ratio_tolerance", type: "real", min: 0, max: 1, def: 0.1, step: 0.01, percent: true, section: "single", adv: true,
      title: "Leave it when nearly right", icon: "size", help: "No change when the screen's shape is this close already.", words: "single_window_aspect_ratio_tolerance" },

    // ---- Moving and floating ----
    { key: "resizeOnBorder", hypr: "general:resize_on_border", type: "bool", def: false, section: "resize",
      title: "Resize by dragging the border", icon: "size", words: "resize on border drag mouse" },
    { key: "borderGrab", hypr: "general:extend_border_grab_area", type: "int", min: 0, max: 100, usual: 50, def: 15, section: "resize", needs: { resizeOnBorder: true },
      title: "Reach around the border", icon: "mouse", unit: " px", help: "How far beside the border a drag still catches it.", words: "extend_border_grab_area" },
    { key: "borderHoverIcon", hypr: "general:hover_icon_on_border", type: "bool", def: true, section: "resize", needs: { resizeOnBorder: true },
      title: "Change the pointer over a border", icon: "cursor", words: "hover_icon_on_border cursor arrow" },
    { key: "resizeCorner", hypr: "general:resize_corner", type: "int", min: 0, max: 4, def: 0, choices: [[0, "The nearest"], [1, "Top left"], [2, "Top right"], [3, "Bottom right"], [4, "Bottom left"]], section: "resize", adv: true,
      title: "Corner that a floating window resizes from", icon: "size", words: "resize_corner floating" },
    { key: "animateResize", hypr: "misc:animate_manual_resizes", type: "bool", def: false, section: "resize", adv: true,
      title: "Animate resizing by hand", icon: "animation", words: "animate_manual_resizes" },

    { key: "snapFloating", hypr: "general:snap:enabled", type: "bool", def: false, section: "snap",
      title: "Snap floating windows", icon: "windows", help: "A floating window snaps to the screen edge and to other windows near it.", words: "snap floating magnet edge" },
    { key: "snapWindowGap", hypr: "general:snap:window_gap", type: "int", min: 0, max: 100, def: 10, section: "snap", needs: { snapFloating: true },
      title: "Snap to windows from", icon: "windows", unit: " px", words: "snap window_gap distance" },
    { key: "snapMonitorGap", hypr: "general:snap:monitor_gap", type: "int", min: 0, max: 100, def: 10, section: "snap", needs: { snapFloating: true },
      title: "Snap to the screen edge from", icon: "display", unit: " px", words: "snap monitor_gap distance" },
    { key: "snapGaps", hypr: "general:snap:respect_gaps", type: "bool", def: false, section: "snap", needs: { snapFloating: true },
      title: "Keep the window gaps when snapping", icon: "spacing", words: "snap respect_gaps" },
    { key: "snapOverlap", hypr: "general:snap:border_overlap", type: "bool", def: false, section: "snap", needs: { snapFloating: true }, adv: true,
      title: "Snapped borders overlap", icon: "size", help: "Two windows share one border's width.", words: "snap border_overlap" },

    { key: "dragThreshold", hypr: "binds:drag_threshold", type: "int", min: 0, max: 200, usual: 60, def: 0, section: "drag",
      title: "Start dragging after", icon: "mouse", unit: " px", help: "A little more stops accidental moves with Super and the mouse. Needs the drag shortcuts to ask for it.", words: "drag_threshold move mouse accident" },
    { key: "dragCentre", hypr: "binds:drag_center_window", since: "0.57", type: "bool", def: true, section: "drag",
      title: "A dragged tiled window jumps to the pointer", icon: "mouse", words: "drag_center_window center" },
    { key: "animateDrag", hypr: "misc:animate_mouse_windowdragging", type: "bool", def: false, section: "drag",
      title: "Animate dragged windows", icon: "animation", help: "They follow the pointer softly.", words: "animate_mouse_windowdragging smooth" },
    { key: "floatNewOnscreen", hypr: "misc:new_float_force_onscreen", since: "0.57", type: "int", min: 0, max: 2, def: 2, choices: ONSCREEN, section: "drag",
      title: "New floating windows open on the screen", icon: "display", words: "new_float_force_onscreen offscreen" },
    { key: "floatOnscreen", hypr: "misc:float_force_onscreen", since: "0.57", type: "int", min: 0, max: 2, def: 0, choices: ONSCREEN, section: "drag",
      title: "Floating windows stay on the screen", icon: "display", words: "float_force_onscreen offscreen" },
    { key: "sizeLimitsTiled", hypr: "misc:size_limits_tiled", type: "bool", def: false, section: "drag", adv: true,
      title: "Smallest and largest size for tiled windows too", icon: "size", words: "size_limits_tiled minsize maxsize" },
    { key: "pinFullscreen", hypr: "binds:allow_pin_fullscreen", type: "bool", def: false, section: "drag", adv: true,
      title: "A pinned window may go fullscreen", icon: "display", words: "allow_pin_fullscreen" },

    // ---- Focus and behaviour ----
    { key: "focusOnActivate", hypr: "misc:focus_on_activate", type: "bool", def: false, section: "focus",
      title: "Focus a window that asks for it", icon: "eye", help: "For example a browser that opens a link from another app.", words: "focus on activate urgent raise" },
    { key: "focusOnClose", hypr: "input:focus_on_close", type: "int", min: 0, max: 2, def: 0, choices: [[0, "The next window"], [1, "The window under the mouse"], [2, "The last one used"]], section: "focus",
      title: "After closing a window, focus", icon: "focus", words: "focus_on_close" },
    { key: "swallowFocusClick", hypr: "input:swallow_focus_click", since: "0.57", type: "bool", def: false, section: "focus",
      title: "The click that focuses does nothing else", icon: "mouse", help: "As on macOS: the first click only brings the window forward.", words: "swallow_focus_click" },
    { key: "focusDialogs", hypr: "general:modal_parent_blocking", type: "bool", def: true, section: "focus",
      title: "A dialog blocks its window", icon: "layers", help: "The window behind takes no clicks until the dialog is closed.", words: "modal_parent_blocking" },
    { key: "floatSwitchFocus", hypr: "input:float_switch_override_focus", type: "int", min: 0, max: 2, def: 1, choices: [[0, "No"], [1, "Between tiled and floating"], [2, "Between floating ones too"]], section: "focus", adv: true,
      title: "Follow the mouse after a layout change", icon: "cursor", words: "float_switch_override_focus" },
    { key: "mouseRefocus", hypr: "input:mouse_refocus", type: "bool", def: true, section: "focus", adv: true,
      title: "Any mouse movement can change the focus", icon: "mouse", help: "Off: only when the pointer crosses into another window.", words: "mouse_refocus follow" },
    { key: "focusShrink", hypr: "input:follow_mouse_shrink", type: "int", min: 0, max: 300, usual: 60, def: 0, section: "focus", adv: true,
      title: "Quiet zone between windows", icon: "spacing", unit: " px", help: "The pointer must be this far inside a window before it takes the focus.", words: "follow_mouse_shrink" },
    { key: "focusMonitorOnMove", hypr: "misc:mouse_move_focuses_monitor", type: "bool", def: true, section: "focus", adv: true,
      title: "The mouse chooses the display in use", icon: "display", words: "mouse_move_focuses_monitor" },
    { key: "focusOnDrag", hypr: "misc:always_follow_on_dnd", type: "bool", def: true, section: "focus", adv: true,
      title: "Focus follows a dragged file", icon: "file", words: "always_follow_on_dnd drag drop" },
    { key: "specialFallthrough", hypr: "input:special_fallthrough", type: "bool", def: false, section: "scratchpad", adv: true,
      title: "Click through the scratchpad", icon: "layers", help: "When it holds only floating windows.", words: "special_fallthrough" },

    { key: "fullscreenUnder", hypr: "misc:on_focus_under_fullscreen", type: "int", min: 0, max: 2, def: 2, choices: [[0, "Stay behind it"], [1, "Take its place"], [2, "End fullscreen"]], section: "fullscreen",
      title: "A window that wants the focus behind it", icon: "display", words: "on_focus_under_fullscreen" },
    { key: "fullscreenAfterClose", hypr: "misc:exit_window_retains_fullscreen", type: "int", min: 0, max: 3, def: 0, choices: [[0, "No"], [1, "Yes"], [2, "Only in a group"], [3, "Only outside groups"]], section: "fullscreen",
      title: "The next window stays fullscreen after closing one", icon: "display", words: "exit_window_retains_fullscreen" },
    { key: "fullscreenCycle", hypr: "binds:movefocus_cycles_fullscreen", type: "bool", def: false, section: "fullscreen",
      title: "Moving the focus changes the fullscreen window", icon: "swap", words: "movefocus_cycles_fullscreen" },
    { key: "fullscreenByApp", hypr: "binds:client_requested_fs_uses_layout_handler", since: "0.57", type: "bool", def: true, section: "fullscreen", adv: true,
      title: "The layout handles an app's own fullscreen", icon: "apps", words: "client_requested_fs_uses_layout_handler f11 video" },
    { key: "allowTearing", hypr: "general:allow_tearing", type: "bool", def: false, section: "fullscreen", adv: true,
      title: "Allow tearing", icon: "speed", help: "Less delay in games. Also needs a window rule with \"Show frames at once\".", words: "allow_tearing immediate latency game" },

    { key: "focusMethod", hypr: "binds:focus_preferred_method", type: "int", min: 0, max: 1, def: 0, choices: [[0, "The one used last"], [1, "The one that touches it most"]], section: "keys",
      title: "Which neighbour gets the focus", icon: "focus", words: "focus_preferred_method direction" },
    { key: "focusNoFallback", hypr: "general:no_focus_fallback", type: "bool", def: false, section: "keys",
      title: "Stop at the last window", icon: "focus", help: "Off: the focus jumps to another window when there is none in that direction.", words: "no_focus_fallback" },
    { key: "monitorFallback", hypr: "binds:window_direction_monitor_fallback", type: "bool", def: true, section: "keys",
      title: "Go on to the next display", icon: "display", help: "When the focus or a window is moved over the screen edge.", words: "window_direction_monitor_fallback" },
    { key: "focusGroupFirst", hypr: "binds:movefocus_cycles_groupfirst", type: "bool", def: false, section: "keys",
      title: "Go through a group's windows first", icon: "layers", words: "movefocus_cycles_groupfirst" },

    { key: "wsBackAndForth", hypr: "binds:workspace_back_and_forth", type: "int", min: 0, max: 2, def: 0, choices: [[0, "Nothing"], [1, "Go back to the last one"], [2, "Go back, per display"]], section: "wsswitch",
      title: "Asking for the workspace you are on", icon: "repeat", words: "workspace_back_and_forth previous" },
    { key: "wsCycles", hypr: "binds:allow_workspace_cycles", type: "bool", def: false, section: "wsswitch",
      title: "Remember the way back", icon: "repeat", help: "Going to the previous workspace again and again steps through both.", words: "allow_workspace_cycles previous" },
    { key: "wsCentre", hypr: "binds:workspace_center_on", type: "int", min: 0, max: 1, def: 1, choices: [[0, "The middle of the screen"], [1, "The last window used"]], section: "wsswitch",
      title: "The pointer goes to", icon: "cursor", help: "When a shortcut moves the pointer to another workspace.", words: "workspace_center_on" },
    { key: "wsHideSpecial", hypr: "binds:hide_special_on_workspace_change", type: "bool", def: false, section: "scratchpad",
      title: "Hide the scratchpad when changing workspace", icon: "layers", words: "hide_special_on_workspace_change special" },
    { key: "wsCloseSpecial", hypr: "misc:close_special_on_empty", type: "bool", def: true, section: "scratchpad",
      title: "Close an empty scratchpad", icon: "layers", words: "close_special_on_empty special" },
    { key: "wsWrap", hypr: "animations:workspace_wraparound", type: "bool", def: false, section: "wsswitch",
      title: "Slide the short way round", icon: "animation", help: "From the last workspace to the first as if they were neighbours.", words: "workspace_wraparound animation" },

    { key: "openWhereStarted", hypr: "misc:initial_workspace_tracking", type: "int", min: 0, max: 2, def: 1, choices: [[0, "The one you are on"], [1, "Where it was started"], [2, "Its child windows too"]], section: "apps",
      title: "An app opens on the workspace", icon: "windows", words: "initial_workspace_tracking" },
    { key: "openTimeout", hypr: "misc:initial_workspace_token_timeout", since: "0.56", type: "int", min: 1, max: 3600, usual: 120, def: 10, section: "apps", adv: true,
      title: "How long that is remembered", icon: "timer", unit: " s", words: "initial_workspace_token_timeout" },
    { key: "swallow", hypr: "misc:enable_swallow", type: "bool", def: false, section: "apps",
      title: "Hide the terminal behind its app", icon: "windows", help: "An app started from a terminal takes the terminal's place until it is closed.", words: "enable_swallow swallowing" },
    { key: "swallowClass", hypr: "misc:swallow_regex", type: "text", pattern: "^[A-Za-z0-9 ._()|^$*+?\\[\\]\\\\-]{0,200}$", maxLength: 200, def: "", section: "apps", needs: { swallow: true },
      title: "Terminals that are hidden", icon: "text", help: "Window classes with | between them.", placeholder: "kitty|foot|Alacritty", problem: "Letters, numbers and the usual pattern signs only.", words: "swallow_regex class terminal" },
    { key: "swallowExcept", hypr: "misc:swallow_exception_regex", type: "text", pattern: "^[A-Za-z0-9 ._()|^$*+?\\[\\]\\\\-]{0,200}$", maxLength: 200, def: "", section: "apps", needs: { swallow: true }, adv: true,
      title: "Not for terminals titled", icon: "text", placeholder: "wev|btop", problem: "Letters, numbers and the usual pattern signs only.", words: "swallow_exception_regex title" },
    { key: "anrDialog", hypr: "misc:enable_anr_dialog", type: "bool", def: true, section: "apps",
      title: "Ask when an app stops answering", icon: "warning", words: "enable_anr_dialog not responding hang kill" },
    { key: "anrPings", hypr: "misc:anr_missed_pings", type: "int", min: 1, max: 20, def: 5, section: "apps", needs: { anrDialog: true }, adv: true,
      title: "Ask after this many tries", icon: "timer", words: "anr_missed_pings not responding" },
    { key: "unfocusedFps", hypr: "misc:render_unfocused_fps", type: "int", min: 1, max: 120, def: 15, section: "apps", adv: true,
      title: "Frames per second in the background", icon: "speed", help: "For windows with the rule \"Keep drawing in the background\".", words: "render_unfocused_fps" },

    // ---- Groups ----
    { key: "groupAuto", hypr: "group:auto_group", type: "bool", def: true, section: "group",
      title: "New windows join the focused group", icon: "layers", words: "auto_group tabs" },
    { key: "groupInsertAfter", hypr: "group:insert_after_current", type: "bool", def: true, section: "group",
      title: "Put them after the current tab", icon: "arrow-right", help: "Off: at the end.", words: "insert_after_current group tab" },
    { key: "groupDrag", hypr: "group:drag_into_group", type: "int", min: 0, max: 2, def: 1, choices: [[0, "No"], [1, "Yes"], [2, "Only onto the tab bar"]], section: "group",
      title: "Drag a window into a group", icon: "mouse", words: "drag_into_group" },
    { key: "groupFocusRemoved", hypr: "group:focus_removed_window", type: "bool", def: true, section: "group",
      title: "Focus a window taken out of a group", icon: "focus", words: "focus_removed_window" },
    { key: "groupMergeDrag", hypr: "group:merge_groups_on_drag", type: "bool", def: true, section: "group", adv: true,
      title: "Drag a group into a group", icon: "layers", words: "merge_groups_on_drag" },
    { key: "groupMergeBar", hypr: "group:merge_groups_on_groupbar", type: "bool", def: true, section: "group", adv: true,
      title: "Drop a group on a tab bar", icon: "layers", words: "merge_groups_on_groupbar" },
    { key: "groupMergeFloat", hypr: "group:merge_floated_into_tiled_on_groupbar", type: "bool", def: false, section: "group", adv: true,
      title: "Drop a floating window on a tiled group", icon: "layers", words: "merge_floated_into_tiled_on_groupbar" },
    { key: "groupOnMove", hypr: "group:group_on_movetoworkspace", type: "bool", def: false, section: "group", adv: true,
      title: "Join the only group on the new workspace", icon: "swap", help: "When a window is moved there.", words: "group_on_movetoworkspace" },
    { key: "groupIgnoreLock", hypr: "binds:ignore_group_lock", type: "bool", def: false, section: "group", adv: true,
      title: "Let keys change a locked group", icon: "lock", words: "ignore_group_lock" },

    { key: "groupBorderActive", hypr: "group:col.border_active", type: "colours", def: { colours: ["#FFFF00/40"], angle: 0 }, section: "groupcolours",
      title: "Border of the focused group", words: "group border active color colour" },
    { key: "groupBorderInactive", hypr: "group:col.border_inactive", type: "colours", def: { colours: ["#777700/40"], angle: 0 }, section: "groupcolours",
      title: "Border of other groups", words: "group border inactive color colour" },
    { key: "groupLockedActive", hypr: "group:col.border_locked_active", type: "colours", def: { colours: ["#FF5500/40"], angle: 0 }, section: "groupcolours", adv: true,
      title: "Border of a focused locked group", words: "group border locked active color colour" },
    { key: "groupLockedInactive", hypr: "group:col.border_locked_inactive", type: "colours", def: { colours: ["#775500/40"], angle: 0 }, section: "groupcolours", adv: true,
      title: "Border of other locked groups", words: "group border locked inactive color colour" },

    { key: "groupBar", hypr: "group:groupbar:enabled", type: "bool", def: true, section: "groupbar",
      title: "Show the tab bar", icon: "windows", words: "groupbar enabled tabs" },
    { key: "barAlone", hypr: "group:groupbar:disable_when_only", since: "0.56", type: "bool", def: false, section: "groupbar", needs: ON_BAR,
      title: "Hide it for a single window", icon: "eye", words: "groupbar disable_when_only" },
    { key: "barStacked", hypr: "group:groupbar:stacked", type: "bool", def: false, section: "groupbar", needs: ON_BAR,
      title: "Tabs below each other", icon: "layers", words: "groupbar stacked vertical" },
    { key: "barColourActive", hypr: "group:groupbar:col.active", type: "colours", def: { colours: ["#FFFF00/40"], angle: 0 }, section: "groupbar", needs: ON_BAR,
      title: "Colour of the current tab", words: "groupbar active color" },
    { key: "barColourInactive", hypr: "group:groupbar:col.inactive", type: "colours", def: { colours: ["#777700/40"], angle: 0 }, section: "groupbar", needs: ON_BAR,
      title: "Colour of other tabs", words: "groupbar inactive color" },
    { key: "barGradients", hypr: "group:groupbar:gradients", type: "bool", def: false, section: "groupbar", needs: ON_BAR,
      title: "Fill the tabs with colour", icon: "palette", help: "Off: only a thin line shows the colour.", words: "groupbar gradients background" },
    { key: "barHeight", hypr: "group:groupbar:height", type: "int", min: 1, max: 64, def: 14, section: "groupbar", needs: ON_BAR,
      title: "Tab height", icon: "size", unit: " px", words: "groupbar height" },
    { key: "barLine", hypr: "group:groupbar:indicator_height", type: "int", min: 0, max: 64, usual: 20, def: 3, section: "groupbar", needs: ON_BAR,
      title: "Line height", icon: "size", unit: " px", words: "groupbar indicator_height" },
    { key: "barLineGap", hypr: "group:groupbar:indicator_gap", type: "int", min: 0, max: 64, usual: 20, def: 0, section: "groupbar", needs: ON_BAR, adv: true,
      title: "Gap between line and words", icon: "spacing", unit: " px", words: "groupbar indicator_gap" },
    { key: "barRounding", hypr: "group:groupbar:rounding", type: "int", min: 0, max: 40, def: 1, section: "groupbar", needs: ON_BAR,
      title: "Rounded line", icon: "size", unit: " px", words: "groupbar rounding" },
    { key: "barRoundingPower", hypr: "group:groupbar:rounding_power", type: "real", min: 1, max: 10, def: 2, step: 0.1, section: "groupbar", needs: ON_BAR, adv: true,
      title: "Shape of the line's corners", icon: "size", words: "groupbar rounding_power squircle" },
    { key: "barRoundEdges", hypr: "group:groupbar:round_only_edges", type: "bool", def: true, section: "groupbar", needs: ON_BAR, adv: true,
      title: "Round only the ends of the line", icon: "size", words: "groupbar round_only_edges" },
    { key: "barFillRounding", hypr: "group:groupbar:gradient_rounding", type: "int", min: 0, max: 40, def: 2, section: "groupbar", needs: { groupBar: true, barGradients: true }, adv: true,
      title: "Rounded tabs", icon: "size", unit: " px", words: "groupbar gradient_rounding" },
    { key: "barFillRoundingPower", hypr: "group:groupbar:gradient_rounding_power", type: "real", min: 1, max: 10, def: 2, step: 0.1, section: "groupbar", needs: { groupBar: true, barGradients: true }, adv: true,
      title: "Shape of the tabs' corners", icon: "size", words: "groupbar gradient_rounding_power squircle" },
    { key: "barFillRoundEdges", hypr: "group:groupbar:gradient_round_only_edges", type: "bool", def: true, section: "groupbar", needs: { groupBar: true, barGradients: true }, adv: true,
      title: "Round only the first and last tab", icon: "size", words: "groupbar gradient_round_only_edges" },
    { key: "barGapsIn", hypr: "group:groupbar:gaps_in", type: "int", min: 0, max: 20, def: 2, section: "groupbar", needs: ON_BAR, adv: true,
      title: "Gap between tabs", icon: "spacing", unit: " px", words: "groupbar gaps_in" },
    { key: "barGapsOut", hypr: "group:groupbar:gaps_out", type: "int", min: 0, max: 20, def: 2, section: "groupbar", needs: ON_BAR, adv: true,
      title: "Gap between the bar and the window", icon: "spacing", unit: " px", words: "groupbar gaps_out" },
    { key: "barUpperGap", hypr: "group:groupbar:keep_upper_gap", type: "bool", def: true, section: "groupbar", needs: ON_BAR, adv: true,
      title: "Keep a gap above the bar", icon: "spacing", words: "groupbar keep_upper_gap" },
    { key: "barBlur", hypr: "group:groupbar:blur", type: "bool", def: false, section: "groupbar", needs: ON_BAR, adv: true,
      title: "Blur behind the tab bar", icon: "opacity", words: "groupbar blur" },
    { key: "barScroll", hypr: "group:groupbar:scrolling", type: "bool", def: true, section: "groupbar", needs: ON_BAR,
      title: "Scroll over the bar to change tab", icon: "scroll", words: "groupbar scrolling wheel" },
    { key: "barMiddleClose", hypr: "group:groupbar:middle_click_close", type: "bool", def: true, section: "groupbar", needs: ON_BAR,
      title: "Middle click closes a tab", icon: "mouse", words: "groupbar middle_click_close" },
    { key: "barPriority", hypr: "group:groupbar:priority", type: "int", min: 0, max: 6, def: 3, section: "groupbar", needs: ON_BAR, adv: true,
      title: "Order among the window's decorations", icon: "layers", words: "groupbar priority" },
    { key: "barLockedActive", hypr: "group:groupbar:col.locked_active", type: "colours", def: { colours: ["#FF5500/40"], angle: 0 }, section: "groupbar", needs: ON_BAR, adv: true,
      title: "Current tab of a locked group", words: "groupbar locked_active color colour" },
    { key: "barLockedInactive", hypr: "group:groupbar:col.locked_inactive", type: "colours", def: { colours: ["#775500/40"], angle: 0 }, section: "groupbar", needs: ON_BAR, adv: true,
      title: "Other tabs of a locked group", words: "groupbar locked_inactive color colour" },

    { key: "groupTitles", hypr: "group:groupbar:render_titles", type: "bool", def: true, section: "grouptext", needs: ON_BAR,
      title: "Show window titles", icon: "text", words: "groupbar render_titles name" },
    { key: "barFont", hypr: "group:groupbar:font_family", type: "text", pattern: "^[A-Za-z0-9 ._-]{0,64}$", maxLength: 64, def: "", section: "grouptext", needs: ON_TITLES,
      title: "Tab font", icon: "text", placeholder: "As the rest of Hyprland", problem: "The name of an installed font, for example Inter.", words: "groupbar font_family" },
    { key: "barFontSize", hypr: "group:groupbar:font_size", type: "int", min: 2, max: 64, usual: 24, def: 8, section: "grouptext", needs: ON_TITLES,
      title: "Tab text size", icon: "text", unit: " px", words: "groupbar font_size" },
    { key: "barTextColour", hypr: "group:groupbar:text_color", type: "colour", def: "white", section: "grouptext", needs: ON_TITLES,
      title: "Text of the current tab", words: "groupbar text_color colour" },
    { key: "barTextColourInactive", hypr: "group:groupbar:text_color_inactive", type: "colour", def: "", section: "grouptext", follows: "barTextColour", needs: ON_TITLES,
      title: "Text of other tabs", help: "Follows the colour above until you choose one.", words: "groupbar text_color_inactive colour" },
    { key: "barTextLockedActive", hypr: "group:groupbar:text_color_locked_active", type: "colour", def: "", section: "grouptext", follows: "barTextColour", needs: ON_TITLES, adv: true,
      title: "Text of a locked group's current tab", words: "groupbar text_color_locked_active colour" },
    { key: "barTextLockedInactive", hypr: "group:groupbar:text_color_locked_inactive", type: "colour", def: "", section: "grouptext", follows: "barTextColour", needs: ON_TITLES, adv: true,
      title: "Text of a locked group's other tabs", words: "groupbar text_color_locked_inactive colour" },
    { key: "barWeightActive", hypr: "group:groupbar:font_weight_active", type: "int", min: 100, max: 1000, def: 400, step: 100, section: "grouptext", needs: ON_TITLES, adv: true,
      title: "Boldness of the current tab", icon: "text", words: "groupbar font_weight_active bold" },
    { key: "barWeightInactive", hypr: "group:groupbar:font_weight_inactive", type: "int", min: 100, max: 1000, def: 400, step: 100, section: "grouptext", needs: ON_TITLES, adv: true,
      title: "Boldness of other tabs", icon: "text", words: "groupbar font_weight_inactive bold" },
    { key: "barTextOffset", hypr: "group:groupbar:text_offset", type: "int", min: -20, max: 20, def: 0, section: "grouptext", needs: ON_TITLES, adv: true,
      title: "Move the words up or down", icon: "arrow-down", unit: " px", words: "groupbar text_offset" },
    { key: "barTextPadding", hypr: "group:groupbar:text_padding", type: "int", min: 0, max: 22, def: 0, section: "grouptext", needs: ON_TITLES, adv: true,
      title: "Room beside the words", icon: "spacing", unit: " px", words: "groupbar text_padding" }
]

OPTIONS.forEach(function (o) { o.path = pathOf(o.hypr) })

function has(object, key) {
    return object !== null && object !== undefined && Object.prototype.hasOwnProperty.call(object, key)
}

function option(key) {
    for (var i = 0; i < OPTIONS.length; i++)
        if (OPTIONS[i].key === key)
            return OPTIONS[i]

    return null
}

// ---------------------------------------------------------------------------
// Reading `hyprctl descriptions`

// One value as it stands after `"current":` on its line. A text is taken
// between its first and last quote: Hyprland does not escape backslashes or
// quotes in it (a window class pattern has both), so the whole answer is not
// always valid JSON.
function readValue(raw) {
    var text = String(raw).trim().replace(/,$/, "").trim()

    if (text === "true" || text === "false")
        return { type: "bool", value: text === "true" }

    if (/^\[.*\]$/.test(text)) {
        var parts = text.slice(1, -1).split(",").map(Number)

        return parts.length === 2 && parts.every(isFinite) ? { type: "vec2", value: parts } : null
    }

    if (text.charAt(0) === "\"") {
        var inner = text.slice(1, text.length > 1 && text.charAt(text.length - 1) === "\"" ? -1 : text.length)

        return { type: "text", value: inner === "[[EMPTY]]" ? "" : inner }
    }

    var n = text === "" || text === "null" ? NaN : Number(text)

    return isFinite(n) ? { type: "number", value: n } : null
}

// The whole answer -> { "decoration:rounding": { type, value, def, min, max } },
// or null when nothing could be read (then Hyprland's options are unknown).
function parseDescriptions(text) {
    var out = {}
    var found = false
    var entry = null

    String(text || "").split("\n").forEach(function (line) {
        var m = /^\s*"(name|default|current|min|max)":\s*(.*)$/.exec(line)

        if (!m)
            return

        var read = readValue(m[2])

        if (m[1] === "name") {
            entry = null

            if (read !== null && read.type === "text" && /^[a-z0-9_:.-]+$/i.test(read.value)) {
                entry = { type: "", value: undefined, def: undefined, min: null, max: null }
                out[read.value] = entry
                found = true
            }
        } else if (entry !== null && read !== null) {
            if (m[1] === "min" || m[1] === "max")
                entry[m[1]] = read.type === "number" ? read.value : null
            else {
                entry[m[1] === "current" ? "value" : "def"] = read.value
                entry.type = read.type
            }
        }
    })

    return found ? out : null
}

// What every window option is set to, in one call. Hyprland 0.55 and 0.56 say
// "current" in their descriptions, but it is not the real value there (a
// number is 0 or the default, a switch is off; 0.57 has it right), so the
// value is asked for by name as well.
function valuesCommand() {
    var names = OPTIONS.map(function (o) { return o.hypr })
        .filter(function (name, i, all) { return all.indexOf(name) === i })

    var text = names.map(function (name) { return "getoption " + name }).join(" ; ")

    return "hyprctl -j --batch \"" + HyprEval.pad(text, "[[BATCH]]j/" + text.replace(/;\s*/g, ";j/")) + "\""
}

// The answers: one line for each option Hyprland has, read by its name. A
// colour comes as a number here and as hexadecimal text in the descriptions.
function answeredValues(text, info) {
    var out = {}

    String(text || "").split("\n").forEach(function (line) {
        var m = /^\{"option": "([^"]+)", "[a-z0-9_]+": (.*), "set": (?:true|false) \}\s*$/.exec(line)
        var read = m ? readValue(m[2]) : null

        if (read === null)
            return

        var known = info ? info[m[1]] : undefined

        out[m[1]] = read.type === "number" && known !== undefined && known.type === "text" ? read.value.toString(16) : read.value
    })

    return out
}

// The current values alone: { "decoration:rounding": 12 }.
function currentValues(info) {
    var out = {}

    Object.keys(info || {}).forEach(function (name) {
        if (info[name].value !== undefined)
            out[name] = info[name].value
    })

    return out
}

// Gaps come as "5 5 5 5" (top right bottom left): the first number is the one
// shown when a single number is wanted.
function firstNumber(value) {
    if (typeof value === "number")
        return value

    var m = /^\s*(-?[0-9]+(?:\.[0-9]+)?)/.exec(String(value === undefined || value === null ? "" : value))

    return m ? Number(m[1]) : NaN
}

// ---------------------------------------------------------------------------
// What the running Hyprland supports

// "0.55", "0.56" ...: told from the newest option the running Hyprland has.
function versionOf(info) {
    var found = "0.55"

    OPTIONS.forEach(function (o) {
        if (o.since && has(info, o.hypr) && Number(o.since.slice(2)) > Number(found.slice(2)))
            found = o.since
    })

    return found
}

// `info` is what parseDescriptions gave (null: not read yet). Without it only
// what every supported version has counts as supported. Rows of the other
// tables (WindowRules.js, WindowPlaces.js) have no option of their own in
// Hyprland (`hypr`), so for them the version decides.
function supported(o, info) {
    if (!o)
        return false
    if (!info || o.since === undefined && o.hypr === undefined)
        return !o.since
    if (o.hypr === undefined)
        return Number(versionOf(info).slice(2)) >= Number(o.since.slice(2))

    return has(info, o.hypr)
}

// The range a slider and the written value may use: Hyprland's own limits
// inside the ones above. `limitsOf`: a row that keeps to the limits of another
// Hyprland option.
function limits(o, info) {
    var lo = o.min
    var hi = o.max
    var name = o.limitsOf || o.hypr

    // A few options were on/off before they got more choices.
    if (info && has(info, name) && info[name].type === "bool")
        hi = Math.min(hi, 1)

    if (info && has(info, name)) {
        if (info[name].min !== null) lo = Math.max(lo, info[name].min)
        if (info[name].max !== null) hi = Math.min(hi, info[name].max)
    }

    return lo < hi ? { min: lo, max: hi } : { min: o.min, max: o.max }
}

// How far a slider goes: the usual range, or more when the value is past it.
function sliderMax(o, info, value) {
    var hi = limits(o, info).max

    return o.usual === undefined ? hi : Math.min(hi, Math.max(o.usual, typeof value === "number" ? value : 0))
}

function sliderMin(o, info, value) {
    var lo = limits(o, info).min

    return o.usual === undefined || lo >= 0 ? lo : Math.max(lo, Math.min(-o.usual, typeof value === "number" ? value : 0))
}

// The choices this Hyprland knows, as [{ value, label }] with text values. A
// value that is not in the list (a Lua layout) is added by its own name.
function choicesOf(o, info, value) {
    var range = o.type === "int" ? limits(o, info) : null
    var list = o.choices.filter(function (c) { return range === null || (c[0] >= range.min && c[0] <= range.max) })
        .map(function (c) { return { value: String(c[0]), label: c[1] } })

    if (value !== undefined && !list.some(function (c) { return c.value === String(value) }))
        list.push({ value: String(value), label: String(value) })

    return list
}

// ---------------------------------------------------------------------------
// Values

var MAX_COLOURS = 10

// A clean value for one option, or undefined when it cannot be used.
function clean(o, value) {
    if (o.type === "bool")
        return typeof value === "boolean" ? value : undefined

    if (o.type === "choice")
        return typeof value === "string" && o.oneOf.indexOf(value) >= 0 ? value : undefined

    if (o.type === "text")
        return typeof value === "string" && value.length <= o.maxLength && (value === "" || new RegExp(o.pattern).test(value)) ? value : undefined

    if (o.type === "colour")
        return ThemeTints.cleanSpec(value)

    if (o.type === "colours")
        return cleanGradient(value)

    if (typeof value !== "number" || !isFinite(value))
        return undefined

    var n = Math.max(o.min, Math.min(o.max, value))

    return o.type === "int" ? Math.round(n) : Math.round(n * 10000) / 10000
}

// { colours: [1 to 10 colour texts], angle: 0..359 } or undefined.
function cleanGradient(value) {
    if (value === null || typeof value !== "object" || !Array.isArray(value.colours))
        return undefined

    var colours = value.colours.map(ThemeTints.cleanSpec).filter(function (c) { return c !== undefined }).slice(0, MAX_COLOURS)
    var angle = typeof value.angle === "number" && isFinite(value.angle) ? Math.round(value.angle) : 0

    return colours.length === 0 ? undefined : { colours: colours, angle: ((angle % 360) + 360) % 360 }
}

// "5 6 7 8" (top right bottom left) or one number -> { top, right, bottom, left } or null.
function sidesOf(raw) {
    var n = String(raw === undefined || raw === null ? "" : raw).trim().split(/\s+/).map(Number)

    if (n[0] !== n[0] || String(raw === undefined || raw === null ? "" : raw).trim() === "")
        return null

    return n.length === 4 && n.every(isFinite) ? { top: n[0], right: n[1], bottom: n[2], left: n[3] }
        : { top: n[0], right: n[0], bottom: n[0], left: n[0] }
}

// The rows that make up one Hyprland value together.
function partsOf(hypr) {
    return OPTIONS.filter(function (o) { return o.hypr === hypr })
}

// What Hyprland's own value means for this row (undefined: nothing usable).
// `values`: what is stored, because a side that was set on its own must not
// show up as the gap of all sides.
function fromHyprland(o, raw, values) {
    if (raw === undefined || raw === null)
        return undefined

    if (o.part === "x" || o.part === "y")
        return Array.isArray(raw) ? clean(o, raw[o.part === "x" ? 0 : 1]) : undefined

    if (o.hypr === "general:gaps_in" || o.hypr === "general:gaps_out") {
        var sides = sidesOf(raw)

        if (sides === null)
            return undefined
        if (o.part === "sides")
            return clean(o, sides[o.sides[0]])

        var own = {}
        partsOf(o.hypr).forEach(function (part) {
            if (part.part === "sides" && values && has(values, part.key))
                part.sides.forEach(function (side) { own[side] = true })
        })
        var free = ["right", "bottom", "left", "top"].filter(function (side) { return !own[side] })

        return clean(o, sides[free.length > 0 ? free[0] : "right"])
    }

    if (o.type === "bool")
        return raw === 1 || raw === true
    if (o.type === "choice")
        return o.other && typeof raw === "string" && raw !== "" ? raw : clean(o, raw)
    if (o.type === "text")
        return typeof raw === "string" ? raw.slice(0, o.maxLength) : undefined
    if (o.type === "colour")
        return clean(o, ThemeTints.fromHyprColour(raw))
    if (o.type === "colours")
        return cleanGradient(ThemeTints.fromHyprGradient(raw))
    if (typeof raw === "boolean")
        return clean(o, raw ? 1 : 0)

    return clean(o, firstNumber(raw))
}

function same(a, b) {
    return JSON.stringify(a) === JSON.stringify(b)
}

// What the row of one option shows: the stored value, else Hyprland's real
// value (`hypr`: { hyprName: value }), else Hyprland's default.
function shown(o, values, hypr) {
    if (values && has(values, o.key))
        return values[o.key]

    // Not set in Hyprland either, or as good as: what it follows is shown.
    var v = hypr && has(hypr, o.hypr) ? fromHyprland(o, hypr[o.hypr], values) : undefined

    if (o.follows !== undefined && (v === undefined || same(v, o.def)))
        return shown(option(o.follows), values, hypr)

    // One side of a gap follows the gap of all sides until it is set.
    if (o.part === "sides") {
        var whole = partsOf(o.hypr)[0]

        if (values && has(values, whole.key))
            return values[whole.key]
    }

    return v === undefined ? o.def : v
}

// Whether the row does anything with the values that count now.
function inUse(o, effective) {
    return met(o.needs, effective) && met(sectionOf(o.section).needs, effective)
}

function met(needs, effective) {
    return Object.keys(needs || {}).every(function (key) {
        var wanted = needs[key]

        return Array.isArray(wanted) ? wanted.indexOf(effective[key]) >= 0 : effective[key] === wanted
    })
}

// What is said under the title of a row.
function noteOf(o, value) {
    if (o.notes === undefined)
        return o.help || ""

    return o.notes[String(value)] || o.otherNote || o.help || ""
}

// "" when the running Hyprland has this option, else why it cannot be set.
function missing(o, info) {
    if (supported(o, info))
        return ""

    return o.since !== undefined ? "Needs Hyprland " + o.since + " or newer." : "This version of Hyprland does not have it."
}

// ---------------------------------------------------------------------------
// Lua

// Hyprland's text for one colour, or its table for a gradient; "" while the
// theme's colour is not known.
function coloursLua(gradient, context, single) {
    var list = gradient.colours.map(function (c) { return ThemeTints.hyprColour(c, context) })

    if (list.some(function (c) { return c === "" }))
        return ""

    if (list.length === 1 || single)
        return Quote.lua(list[0])

    return "{ angle = " + gradient.angle + ", colors = { " + list.map(Quote.lua).join(", ") + " } }"
}

// True when Hyprland takes several colours here (shadow and glow: from 0.56).
function takesGradient(o, info) {
    if (info && has(info, o.hypr))
        return /deg$/.test(String(info[o.hypr].def !== undefined ? info[o.hypr].def : info[o.hypr].value))

    return o.gradientSince === undefined
}

// An option that Hyprland knows as one value and that has several rows here
// (gaps, an offset). What was not chosen stays as Hyprland has it when the Lua
// runs: in the settings file that is what hyprland.lua says, and it is right
// too when a value was just taken back or a mode is on.
function partLua(o, values) {
    var parts = partsOf(o.hypr)
    var now = "hl.get_config(" + Quote.lua(o.path.join(".")) + ")"

    if (o.part === "x" || o.part === "y") {
        var texts = parts.map(function (part) { return has(values, part.key) ? String(values[part.key]) : "v." + part.part })
        var all = "{ " + texts.join(", ") + " }"

        return parts.every(function (part) { return has(values, part.key) }) ? all
            : "(function(v) v = type(v) == \"table\" and v or { x = " + parts[0].def + ", y = " + parts[1].def + " } return " + all + " end)(" + now + ")"
    }

    // Gaps: the gap of all sides, then each side set on its own.
    var whole = parts[0]
    var alone = parts.filter(function (part) { return part.part === "sides" && has(values, part.key) })
    var sides = sidesOf(has(values, whole.key) ? values[whole.key] : whole.def)
    var chosen = {}

    alone.forEach(function (part) {
        part.sides.forEach(function (side) { chosen[side] = values[part.key] })
    })

    if (!has(values, whole.key) && Object.keys(chosen).length < 4)
        return "(function(v) v = type(v) == \"table\" and v or { bottom = " + sides.bottom + ", left = " + sides.left + ", right = " + sides.right + ", top = " + sides.top + " } "
            + Object.keys(chosen).sort().map(function (side) { return "v." + side + " = " + chosen[side] }).join(" ") + " return v end)(" + now + ")"

    Object.keys(chosen).forEach(function (side) { sides[side] = chosen[side] })

    if (sides.top === sides.right && sides.top === sides.bottom && sides.top === sides.left)
        return String(sides.top)

    return "{ bottom = " + sides.bottom + ", left = " + sides.left + ", right = " + sides.right + ", top = " + sides.top + " }"
}

function valueLua(o, value, info, context) {
    if (o.type === "bool")
        return value ? "true" : "false"
    if (o.type === "choice" || o.type === "text")
        return Quote.lua(value)
    if (o.type === "colour")
        return Quote.lua(ThemeTints.hyprColour(value, context))
    if (o.type === "colours")
        return coloursLua(value, context, !takesGradient(o, info))

    var range = limits(o, info)

    return String(Math.max(range.min, Math.min(range.max, value)))
}

// The stored window options as [{ path, text }] for one hl.config table.
// Left out: what the running Hyprland does not have, and a theme colour while
// the theme's colour is not known.
function luaItems(values, info, context) {
    var items = []
    var done = {}

    OPTIONS.forEach(function (o) {
        if (!values || !has(values, o.key) || !supported(o, info || null) || done[o.hypr])
            return

        var split = partsOf(o.hypr).length > 1
        var text = split ? partLua(o, values) : valueLua(o, values[o.key], info || null, context)

        if (split)
            done[o.hypr] = true
        if (text !== "" && text !== "\"\"" || o.type === "text")
            items.push({ path: o.path, text: text })
    })

    return items
}

// True when a stored colour changes with the theme, so it must be sent again
// when the accent (or DynoShell's shadow) changes.
function followsTheme(values) {
    return OPTIONS.some(function (o) {
        if (!values || !has(values, o.key))
            return false
        if (o.type === "colour")
            return ThemeTints.followsTheme(values[o.key])

        return o.type === "colours" && values[o.key].colours.some(ThemeTints.followsTheme)
    })
}

// ---------------------------------------------------------------------------
// The page

function sectionsOf(tab) {
    return SECTIONS.filter(function (section) { return section.tab === tab })
}

function sectionOf(id) {
    return SECTIONS.filter(function (section) { return section.id === id })[0] || { id: id }
}

function rowsOf(section, folded) {
    return OPTIONS.filter(function (o) { return o.section === section && (o.adv === true) === folded })
}

function allRowsOf(section) {
    return rowsOf(section, false).concat(rowsOf(section, true))
}

function keysOf(tab) {
    var ids = sectionsOf(tab).map(function (section) { return section.id })

    return OPTIONS.filter(function (o) { return ids.indexOf(o.section) >= 0 }).map(function (o) { return o.key })
}

// The page of the Settings window that has the tab.
function pageOf(tab) {
    return ["look", "borders", "shadow", "blur"].indexOf(tab) >= 0 ? "windowlook" : tab === "switching" ? "workspaces" : "windows"
}

// For the search of the Settings window (SettingsCatalog.js).
function searchEntries() {
    return OPTIONS.map(function (o) {
        var tab = sectionOf(o.section).tab

        return { page: pageOf(tab), title: o.title, keywords: o.words, tab: tab }
    })
}
