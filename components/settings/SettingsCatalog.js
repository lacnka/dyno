.pragma library
.import "../data/WindowOptions.js" as WindowOptions
.import "../data/TitleBars.js" as TitleBars

// The structure of the Settings window: which groups and pages exist, and
// what can be found by searching. Pure data and pure functions, unit-tested.
//
// A page is one QML file in components/settings/pages/ (its `component`).
// An entry names one thing on a page. `title` must match the `title` (or
// the text or label) of the item on that page, because the window scrolls to
// the item with that name; an entry with `top: true` opens the page at its
// top instead (use it for things that have no single item, such as the rows
// of the shortcuts list). On a page with tabs, a `top` entry also names its
// `tab`, so the page opens on the tab that holds it. A page whose rows are
// built from a list of options names that file (components/data/) as its
// `table`; those rows are searched too.

var GROUPS = [
    { id: "look", label: "Look" },
    { id: "windows", label: "Windows" },
    { id: "shell", label: "DynoShell" },
    { id: "connections", label: "Connections" },
    { id: "devices", label: "Devices" },
    { id: "general", label: "General" },
    { id: "computer", label: "This computer" }
]

var PAGES = [
    { id: "appearance", group: "look", label: "Appearance", icon: "appearance",
      component: "AppearancePage", parts: ["GlassOptions"],
      subtitle: "Light or dark, over 60 accent themes, custom colour, liquid glass, the logo, motion and shadows." },
    { id: "wallpaper", group: "look", label: "Wallpaper", icon: "wallpaper",
      component: "WallpaperPage",
      subtitle: "A picture behind every window, per display, with a slideshow." },
    { id: "icons", group: "look", label: "Icons", icon: "apps",
      component: "IconsPage",
      subtitle: "16 icon styles, app icons from an installed theme, and single icons changed on their own." },

    { id: "windows", group: "windows", label: "Windows", icon: "windows",
      component: "WindowsPage",
      tables: ["WindowOptions", "WindowModes", "WindowShortcuts"], parts: ["NewWindowSettings"],
      subtitle: "How they open, layouts, moving, focus, groups, shortcuts, gaming and power saving." },
    { id: "windowlook", group: "windows", label: "Window Look", icon: "palette",
      component: "WindowLookPage",
      tables: ["WindowOptions", "WindowAnimations", "TitleBars"], parts: ["WindowStyleList", "TitleBarSettings", "WindowFadeSettings"],
      subtitle: "Complete styles, title bars, gaps, corners, borders, shadow, glow and glass." },
    { id: "windowmotion", group: "windows", label: "Window Motion", icon: "animation",
      component: "WindowMotionPage",
      tables: ["WindowAnimations"], parts: ["CurveTiles"],
      subtitle: "How windows, workspaces and panels move, and the curves they follow." },
    { id: "workspaces", group: "windows", label: "Workspaces", icon: "layers",
      component: "WorkspacesPage",
      tables: ["WindowOptions", "WindowPlaces"], parts: ["WindowPlaceList"],
      subtitle: "Settings for one workspace or screen, switching, and the scratchpad." },
    { id: "windowrules", group: "windows", label: "App Rules", icon: "compose",
      component: "WindowRulesPage",
      tables: ["WindowRules"], parts: ["WindowRuleList"],
      subtitle: "Where the windows of one app open and how they look; rules for bars and panels." },

    { id: "island", group: "shell", label: "Island & Popups", icon: "island",
      component: "IslandPage",
      subtitle: "Position, shape, what the idle Island shows and how its popups sit." },
    { id: "controlcentre", group: "shell", label: "Control Centre", icon: "controlcentre",
      component: "ControlCentrePage",
      subtitle: "What it shows and in which order, its buttons, Caffeine and clipboard history." },
    { id: "notifications", group: "shell", label: "Notifications", icon: "notifications",
      component: "NotificationsPage",
      subtitle: "Banners, Mako and the Do Not Disturb schedule." },
    { id: "lockscreen", group: "shell", label: "Lock Screen", icon: "lock",
      component: "LockScreenPage",
      subtitle: "A macOS-style lock screen, its shortcut and what to do if it fails." },
    { id: "weather", group: "shell", label: "Weather", icon: "weather",
      component: "WeatherPage",
      subtitle: "Location and units." },

    { id: "wifi", group: "connections", label: "Wi-Fi", icon: "wifi",
      component: "WifiPage",
      subtitle: "Join networks, sort and filter the list, address and DNS, hidden networks and a hotspot." },
    { id: "bluetooth", group: "connections", label: "Bluetooth", icon: "bluetooth",
      component: "BluetoothPage",
      subtitle: "Pair, connect and forget devices; how long this computer stays visible." },
    { id: "network", group: "connections", label: "Network", icon: "network",
      component: "NetworkPage",
      subtitle: "Internet status and check, airplane mode, the cable and every saved connection." },
    { id: "vpn", group: "connections", label: "VPN", icon: "vpn",
      component: "VpnPage",
      subtitle: "Connect, add and remove VPN and WireGuard connections; files found in Downloads." },

    { id: "display", group: "devices", label: "Display", icon: "display",
      component: "DisplayPage",
      subtitle: "Monitors, resolution, scale, arrangement and brightness." },
    { id: "sound", group: "devices", label: "Sound", icon: "sound",
      component: "SoundPage",
      subtitle: "Speakers, microphone, app volumes, sound cards and fixing no sound." },
    { id: "keyboard", group: "devices", label: "Keyboard", icon: "keyboard",
      component: "KeyboardPage", embeds: ["KeybindingsPage"],
      subtitle: "Input languages, input methods, system language and region, typing helpers and shortcuts." },
    { id: "pointer", group: "devices", label: "Mouse & Touchpad", icon: "mouse",
      component: "PointerPage",
      subtitle: "Pointer, touchpad, gestures, cursor and a test area." },
    { id: "power", group: "devices", label: "Power", icon: "power",
      component: "PowerPage",
      subtitle: "The battery, the power mode, battery notices and what happens when idle." },

    { id: "datetime", group: "general", label: "Date & Time", icon: "datetime",
      component: "DateTimePage",
      subtitle: "The clock, the calendar, the time zone and world clocks." },
    { id: "ringtones", group: "general", label: "Ringtones", icon: "notifications",
      component: "RingtonesPage",
      subtitle: "DynoShell's own sounds: packs, which events ring, tones per app, alarms and quiet times." },
    { id: "accessibility", group: "general", label: "Accessibility", icon: "accessibility",
      component: "AccessibilityPage",
      subtitle: "Zoom, larger text, colour filters, night light, visual alerts, key repeat and reduced motion." },

    { id: "hyprland", group: "computer", label: "Hyprland", icon: "system",
      component: "HyprlandPage",
      subtitle: "DynoShell as your Hyprland config, the apps that start with it, and environment variables." },
    { id: "updates", group: "computer", label: "Updates", icon: "reset",
      component: "UpdatesPage",
      subtitle: "New versions, what is new in them, and going back." },
    { id: "config", group: "computer", label: "Backup & Reset", icon: "backup",
      component: "ConfigPage",
      subtitle: "Profiles, export and import, and reset to defaults." },
    { id: "about", group: "computer", label: "About", icon: "about",
      component: "AboutPage",
      subtitle: "This computer, the DynoShell version, detected programs and where settings are stored." }
]

// Page ids used before the window was reorganised.
var LEGACY_PAGES = {
    general: "island",
    idle: "island",
    keybindings: "keyboard",
    animation: "appearance",
    shadow: "appearance",
    popups: "island",
    system: "about"
}

// Old pages that became a tab of another page (R53): the tab they open.
var LEGACY_TABS = {
    idle: "idle",
    keybindings: "shortcuts",
    animation: "motion",
    shadow: "shadows",
    popups: "popups",
    system: "computer"
}

function legacyTab(id) {
    var key = String(id === undefined || id === null ? "" : id)

    return Object.prototype.hasOwnProperty.call(LEGACY_TABS, key) ? LEGACY_TABS[key] : ""
}

var ENTRIES = [
    // Appearance
    { page: "appearance", title: "Appearance mode", keywords: "dark light theme night day auto system" },
    { page: "appearance", title: "Accent theme", keywords: "colour color accent palette theme blue green pink amber purple red orange yellow teal cyan grey neutral" },
    { page: "appearance", title: "Custom colour", keywords: "color hex rgb own accent pick picker" },
    { page: "appearance", title: "Custom colour hue", keywords: "color hue wheel rainbow slider accent" },
    { page: "appearance", title: "Surface tint", keywords: "background tinted colour color surfaces" },
    { page: "appearance", title: "Liquid glass", keywords: "transparent see-through translucent blur frosted acrylic ios macos tahoe island popup pill menu look clear tinted smoked prism", top: true, tab: "glass" },
    { page: "appearance", title: "Glass popups", keywords: "liquid glass control centre calendar solid", tab: "glass" },
    { page: "appearance", title: "Glass pills", keywords: "liquid glass workspaces tray waveform solid", tab: "glass" },
    { page: "appearance", title: "Glass menus", keywords: "liquid glass tray window menu solid", tab: "glass" },
    { page: "appearance", title: "How clear the glass is", keywords: "liquid glass transparency opacity see-through", tab: "glass" },
    { page: "appearance", title: "How clear popups are", keywords: "liquid glass transparency opacity see-through menus", tab: "glass" },
    { page: "appearance", title: "Keep text readable", keywords: "liquid glass contrast legible accessibility", tab: "glass" },
    { page: "appearance", title: "Colour in the glass", keywords: "liquid glass color tint tinted accent", tab: "glass" },
    { page: "appearance", title: "How much colour", keywords: "liquid glass color tint strength", tab: "glass" },
    { page: "appearance", title: "Grain", keywords: "liquid glass noise frosted specks texture", tab: "glass" },
    { page: "appearance", title: "Light on the rim", keywords: "liquid glass edge shine highlight bright specular", tab: "glass" },
    { page: "appearance", title: "Where the light comes from", keywords: "liquid glass angle direction degrees", tab: "glass" },
    { page: "appearance", title: "Light on the far side", keywords: "liquid glass edge reflection opposite", tab: "glass" },
    { page: "appearance", title: "Width of the rim", keywords: "liquid glass edge bevel thick thin", tab: "glass" },
    { page: "appearance", title: "Thickness of the glass", keywords: "liquid glass depth shade glow bevel", tab: "glass" },
    { page: "appearance", title: "Rainbow on the rim", keywords: "liquid glass chromatic aberration prism dispersion colours", tab: "glass" },
    { page: "appearance", title: "Colour of the light", keywords: "liquid glass rim color edge", tab: "glass" },
    { page: "appearance", title: "Only the wallpaper shows through", keywords: "liquid glass xray x-ray windows behind", tab: "glass" },
    { page: "appearance", title: "Solid on battery power", keywords: "liquid glass laptop saver unplugged", tab: "glass" },
    { page: "accessibility", title: "Text contrast", keywords: "accessibility readable high contrast outlines", tab: "vision" },
    { page: "appearance", title: "Dark surfaces", keywords: "black graphite grey gray oled amoled background" },
    { page: "appearance", title: "Operating System Logo", keywords: "logo os distro arch fedora ubuntu apple windows icon" },
    { page: "appearance", title: "Colours from the artwork", keywords: "colors cover album art media accent music" },
    { page: "appearance", title: "Outline around surfaces", keywords: "border line stroke edge outline island pill" },
    { page: "appearance", title: "Outline width", keywords: "border thickness stroke outline" },
    { page: "accessibility", title: "Interface font", keywords: "font typeface family text type letters", tab: "vision" },

    // Windows (R53)
    { page: "windowrules", title: "Another app", keywords: "window rule add app class match", tab: "rules" },
    { page: "windowrules", title: "Picture-in-Picture", keywords: "pip video corner float always on top window rule", tab: "rules" },
    { page: "windowrules", title: "Open and save windows", keywords: "dialog dialogs file chooser float centre center window rule", tab: "rules" },
    { page: "windowrules", title: "Video players", keywords: "awake opaque mpv vlc window rule", tab: "rules" },
    { page: "windowrules", title: "Steam games", keywords: "game gaming tearing fullscreen immediate window rule", tab: "rules" },
    { page: "windowrules", title: "Password manager", keywords: "hide screen share recording privacy keepassxc bitwarden window rule", tab: "rules" },
    { page: "windowrules", title: "Remote desktops", keywords: "remmina virt-manager shortcuts inhibit window rule", tab: "rules" },
    { page: "windowrules", title: "X11 apps", keywords: "xwayland border window rule", tab: "rules" },
    { page: "windowlook", title: "Window styles", keywords: "preset theme look one click macos gnome windows 11 glass frost neon rainbow aurora sunset minimal gaming jelly comic focus phone tiling rice", top: true, tab: "styles" },
    { page: "windows", title: "How new windows open", keywords: "floating tiled layout maximised maximized fullscreen default always app start", tab: "new" },
    { page: "windows", title: "Size of floating windows", keywords: "new windows open big small half", tab: "new" },
    { page: "windowlook", title: "Title bars on all windows", keywords: "titlebar macos tahoe traffic lights red yellow green close minimise maximise header hyprbars plugin csd", tab: "titlebar" },
    { page: "windows", title: "Keys and mouse for windows", keywords: "window shortcuts keybindings binds hyprland move focus resize close float fullscreen mouse suggested", top: true, tab: "shortcuts" },
    { page: "windows", title: "Go to a window", keywords: "focus next previous alt tab switch shortcut keys", tab: "shortcuts" },
    { page: "windows", title: "Move windows", keywords: "swap nudge centre center shortcut keys", tab: "shortcuts" },
    { page: "windows", title: "Resize windows", keywords: "wider narrower taller bigger smaller shortcut keys", tab: "shortcuts" },
    { page: "windows", title: "Windows with the mouse", keywords: "drag super button wheel move resize shortcut", tab: "shortcuts" },
    { page: "windows", title: "Float, fullscreen and close", keywords: "maximise maximize pin quit kill picture in picture shortcut keys", tab: "shortcuts" },
    { page: "windows", title: "Place windows on the screen", keywords: "snap half quarter third left right tile shortcut keys", tab: "shortcuts" },
    { page: "windows", title: "Change the tiling layout", keywords: "togglesplit preselect master dwindle scrolling column shortcut keys", tab: "shortcuts" },
    { page: "windows", title: "Group windows", keywords: "tabs lock join shortcut keys", tab: "shortcuts" },
    { page: "windows", title: "Go to a workspace", keywords: "number next previous empty send shortcut keys", tab: "shortcuts" },
    { page: "windows", title: "Use more than one screen", keywords: "monitor next swap shortcut keys", tab: "shortcuts" },
    { page: "windows", title: "Hide windows and get them back", keywords: "minimise minimize scratchpad special shortcut keys", tab: "shortcuts" },
    { page: "windows", title: "Effects and Hyprland itself", keywords: "gaming power saver reload shortcut keys", tab: "shortcuts" },
    { page: "windows", title: "Gaming mode for windows", keywords: "game performance fps fullscreen steam effects off latency", top: true, tab: "automatic" },
    { page: "windows", title: "Power saver for windows", keywords: "battery laptop effects off low", top: true, tab: "automatic" },
    { page: "windows", title: "When an app is fullscreen", keywords: "game gaming automatic effects off", tab: "automatic" },
    { page: "windows", title: "Which apps", keywords: "games only steam wine gamescope", tab: "automatic" },
    { page: "windows", title: "More games", keywords: "minecraft heroic lutris app class", tab: "automatic" },
    { page: "windows", title: "On battery power", keywords: "saver laptop unplugged", tab: "automatic" },
    { page: "windows", title: "When the battery is below", keywords: "saver low percent", tab: "automatic" },
    { page: "windows", title: "With the Power Saver profile", keywords: "eco power-profiles-daemon", tab: "automatic" },
    { page: "windows", title: "No blur", keywords: "gaming saver effect", tab: "automatic" },
    { page: "windows", title: "No shadow and glow", keywords: "gaming saver effect", tab: "automatic" },
    { page: "windows", title: "No animations", keywords: "gaming saver effect", tab: "automatic" },
    { page: "windows", title: "Nothing see-through or dimmed", keywords: "gaming saver effect opacity solid", tab: "automatic" },
    { page: "windows", title: "No gaps and round corners", keywords: "gaming saver effect edge to edge", tab: "automatic" },
    { page: "windowlook", title: "Fade the colours of other windows", keywords: "desaturate saturation unfocused inactive without focus grey gray colour color dim fade", tab: "look" },
    { page: "windowlook", title: "Colour they lose", keywords: "desaturate saturation amount strength unfocused inactive grey gray fade", tab: "look" },
    { page: "windowlook", title: "Keep this look", keywords: "own style save preset name", tab: "styles" },
    { page: "workspaces", title: "Edge to edge when alone", keywords: "smart gaps borders single only one window no gaps maximised maximized monocle", tab: "places" },
    { page: "workspaces", title: "A window on its own", keywords: "smart gaps single only one window alone", tab: "places" },
    { page: "workspaces", title: "A maximised window", keywords: "maximized smart gaps border", tab: "places" },
    { page: "workspaces", title: "Every scratchpad", keywords: "special workspace gaps size border magic", tab: "places" },
    { page: "workspaces", title: "Another workspace", keywords: "workspace rule number name add layout gaps", tab: "places" },
    { page: "workspaces", title: "Settings for one workspace", keywords: "workspace rule layout gaps border rounding persistent name keep empty", top: true, tab: "places" },
    { page: "workspaces", title: "Settings for one screen", keywords: "monitor display rule layout gaps border rounding per output", top: true, tab: "places" },
    { page: "windowrules", title: "Another panel", keywords: "layer rule namespace waybar add", tab: "panels" },
    { page: "windowrules", title: "App launchers", keywords: "rofi wofi fuzzel blur dim layer rule", tab: "panels" },
    { page: "windowrules", title: "Other bars", keywords: "waybar blur layer rule", tab: "panels" },
    { page: "windowrules", title: "Screenshot tools", keywords: "slurp hyprpicker no animation layer rule", tab: "panels" },
    { page: "windowlook", title: "The border turns", keywords: "living border rotate rotating gradient animated borderangle rgb rainbow", tab: "borders" },
    { page: "windowlook", title: "The shadow turns", keywords: "living shadow rotate rotating gradient animated shadowangle", tab: "shadow" },
    { page: "windowlook", title: "The glow turns", keywords: "living glow rotate rotating gradient animated glowangle", tab: "shadow" },
    { page: "windowmotion", title: "Windows open and close", keywords: "window animation popin slide fade open close", tab: "quick" },
    { page: "windowmotion", title: "Workspace switch", keywords: "workspace animation slide fade switch", tab: "quick" },
    { page: "windowmotion", title: "Window animation speed", keywords: "animation speed slow fast hyprland window", tab: "quick" },
    { page: "windowmotion", title: "Curve", keywords: "bezier spring easing overshoot bounce own curve editor animation", tab: "curves" },
    { page: "windowmotion", title: "Workspaces and scratchpad", keywords: "workspace special animation style slide fade", tab: "each" },
    { page: "windowmotion", title: "Fades", keywords: "fade in out dim shadow glow focus dpms animation", tab: "each" },
    { page: "windowmotion", title: "Panels and menus", keywords: "layer popup menu animation slide fade", tab: "each" },
    { page: "windowmotion", title: "Turning colours", keywords: "border shadow glow angle rotate animation", tab: "each" },
    { page: "windowrules", title: "Window rules", keywords: "window rule rules float tile pin workspace opacity screen size position app class", top: true, tab: "rules" },
    { page: "windowrules", title: "Open an app on a workspace", keywords: "window rule assign start always", top: true, tab: "rules" },
    { page: "windowrules", title: "Hide an app from screen sharing", keywords: "window rule privacy share recording no_screen_share", top: true, tab: "rules" },
    { page: "windowrules", title: "Keep the screen awake for an app", keywords: "window rule idle inhibit sleep", top: true, tab: "rules" },
    { page: "windowrules", title: "Panel rules", keywords: "layer rules blur behind bar launcher notifications waybar quickshell popups", top: true, tab: "panels" },
    { page: "windowmotion", title: "Window animations", keywords: "window animation open close workspace switch", top: true, tab: "quick" },

    // Island
    { page: "island", title: "Island top offset", keywords: "position top edge distance margin" },
    { page: "island", title: "Shape of the Island", keywords: "corner corners shape squircle notch round rounded capsule superellipse smooth elegant dynamic island pill popup" },
    { page: "island", title: "Corner smoothness", keywords: "corner squircle superellipse smooth curve round" },
    { page: "island", title: "Popup corner size", keywords: "corner radius rounded round popups cards notification banner" },
    { page: "island", title: "Fine-tuning", keywords: "advanced cover padding date spacing fine tune layout" },
    { page: "island", title: "Window spacing", keywords: "gap spacing windows hyprland" },
    { page: "island", title: "Hover magnification", keywords: "hover grow zoom scale bigger" },
    { page: "island", title: "Vertical content inset", keywords: "padding inset height" },
    { page: "island", title: "Volume and brightness HUD", keywords: "hud overlay level indicator volume brightness" },
    { page: "island", title: "Mini media player", keywords: "music player idle media song" },
    { page: "island", title: "Cover padding", keywords: "artwork album cover round" },
    { page: "island", title: "Date spacing", keywords: "clock date time layout" },
    { page: "island", title: "Waveform pill", keywords: "music media bars equalizer audio pill right" },
    { page: "island", title: "System tray", keywords: "tray icons background apps status notifier pill" },
    { page: "island", title: "Workspace pill", keywords: "workspaces desktops dots switch pill left" },
    { page: "island", title: "Only the Island at rest", keywords: "hide pills beside side around auto hide one pill rest clean minimal bell waveform tray" },
    { page: "island", title: "Window pill", keywords: "windows state floating layout minimised minimized hidden dock taskbar left" },
    { page: "island", title: "What the window pill shows", keywords: "window pill state layout gaming saver minimised" },
    { page: "island", title: "State of the window", keywords: "window pill floating tiled maximised fullscreen" },
    { page: "island", title: "Layout of the workspace", keywords: "window pill dwindle master scrolling monocle" },
    { page: "island", title: "Gaming and Power saver", keywords: "window pill mode mark" },
    { page: "island", title: "Minimised windows", keywords: "window pill minimized hidden icons dots restore bring back" },
    { page: "island", title: "Number on workspace switch", keywords: "workspace badge number switch circle" },
    { page: "island", title: "Microphone and recording dots", keywords: "privacy mic microphone camera screen recording dot indicator" },
    { page: "island", title: "Charging sign", keywords: "battery charging bolt plugged power indicator" },

    // Popups
    { page: "island", title: "Dashboard gap", keywords: "distance spacing" },
    { page: "island", title: "Spotlight gap", keywords: "distance spacing search launcher" },
    { page: "island", title: "Dashboard width", keywords: "size wide" },
    { page: "island", title: "Match Pill Module width", keywords: "size pill module same" },
    { page: "island", title: "Spotlight width", keywords: "size wide search launcher" },
    { page: "island", title: "Spotlight height", keywords: "size tall search launcher results" },
    { page: "island", title: "Other popups gap", keywords: "distance spacing calendar weather notifications control centre" },
    { page: "island", title: "Notification centre width", keywords: "size wide notifications" },
    { page: "island", title: "Calendar width", keywords: "size wide calendar clock" },
    { page: "island", title: "Weather width", keywords: "size wide weather forecast" },
    { page: "island", title: "Close delay", keywords: "close collapse timeout leave pointer delay ms" },

    // Wi-Fi
    { page: "wifi", title: "Wi-Fi", keywords: "wifi wireless network internet radio on off connection" },
    { page: "wifi", title: "Connect automatically", keywords: "autoconnect join saved network automatic wifi" },
    { page: "wifi", title: "Scan for networks", keywords: "search refresh find look wireless wifi" },
    { page: "wifi", title: "Join a network", keywords: "connect password wpa wifi passphrase ssid", top: true, tab: "networks" },
    { page: "wifi", title: "Forget a network", keywords: "remove delete saved password wifi", top: true, tab: "networks" },
    { page: "wifi", title: "Network details", keywords: "ip address router gateway subnet mask hardware mac channel speed band security details wifi", top: true, tab: "networks" },
    { page: "wifi", title: "IP address", keywords: "manual static dhcp automatic ipv4 router subnet mask address wifi", top: true, tab: "networks" },
    { page: "wifi", title: "DNS servers", keywords: "dns cloudflare google quad9 custom search domains resolver wifi", top: true, tab: "networks" },
    { page: "wifi", title: "Private Wi-Fi address", keywords: "mac address random privacy cloned hardware address wifi", top: true, tab: "networks" },
    { page: "wifi", title: "Low data mode", keywords: "metered data limit save data wifi", top: true, tab: "networks" },
    { page: "wifi", title: "Wi-Fi password", keywords: "show saved password copy key passphrase psk wifi", top: true, tab: "networks" },
    { page: "wifi", title: "Hidden network", keywords: "join hidden ssid network name not shown wifi", top: true, tab: "more" },
    { page: "wifi", title: "Hotspot", keywords: "personal hotspot share internet tethering access point wifi", top: true, tab: "more" },
    { page: "wifi", title: "Sort networks", keywords: "order sort strongest signal name alphabetical a to z list wifi" },
    { page: "wifi", title: "Hide weak networks", keywords: "weak signal filter hide far away list wifi" },

    // Bluetooth
    { page: "bluetooth", title: "Bluetooth", keywords: "bluetooth radio adapter on off wireless" },
    { page: "bluetooth", title: "Visible to other devices", keywords: "discoverable visible bluetooth find me" },
    { page: "bluetooth", title: "Scan for devices", keywords: "search refresh find bluetooth nearby" },
    { page: "bluetooth", title: "Pair a device", keywords: "pair connect headphones earbuds speaker mouse keyboard phone controller bluetooth", top: true, tab: "devices" },
    { page: "bluetooth", title: "Forget a device", keywords: "remove unpair delete bluetooth", top: true, tab: "devices" },
    { page: "bluetooth", title: "Hide devices without a name", keywords: "unnamed address beacons phones watches filter hide nearby list bluetooth" },
    { page: "bluetooth", title: "Visible for", keywords: "discoverable timeout minutes how long visible bluetooth" },
    { page: "bluetooth", title: "Allow pairing requests", keywords: "pairable pair incoming request accept bluetooth" },

    // Network
    { page: "network", title: "Airplane mode", keywords: "flight mode radios off wifi bluetooth wireless" },
    { page: "network", title: "Internet status", keywords: "online offline connected connection captive portal reachable" },
    { page: "network", title: "Ethernet cable", keywords: "ethernet lan wired cable network adapter", top: true, tab: "overview" },
    { page: "network", title: "Ethernet details", keywords: "ethernet ip address router dns mtu hardware address manual static", top: true, tab: "overview" },
    { page: "network", title: "DNS servers", keywords: "dns cloudflare google quad9 custom search domains resolver ethernet", top: true, tab: "overview" },
    { page: "network", title: "Check the internet connection", keywords: "connectivity check captive portal hotel sign in login online probe" },
    { page: "network", title: "Saved connections", keywords: "saved profiles connections list remove delete forget old networks manage" },

    // VPN
    { page: "vpn", title: "VPN", keywords: "vpn private tunnel connect disconnect wireguard openvpn", top: true, tab: "connections" },
    { page: "vpn", title: "Configuration file", keywords: "import vpn file conf ovpn path wireguard openvpn" },
    { page: "vpn", title: "VPN type", keywords: "wireguard openvpn kind import" },
    { page: "vpn", title: "Import VPN", keywords: "add new vpn wireguard openvpn file conf ovpn" },
    { page: "vpn", title: "WireGuard", keywords: "wireguard wg vpn tunnel conf", top: true, tab: "add" },
    { page: "vpn", title: "OpenVPN", keywords: "openvpn ovpn vpn tunnel", top: true, tab: "add" },
    { page: "vpn", title: "Remove VPN", keywords: "delete forget vpn connection", top: true, tab: "connections" },
    { page: "vpn", title: "VPN files in Downloads", keywords: "downloads folder file conf ovpn find import vpn", top: true, tab: "add" },

    // Wallpaper
    { page: "icons", title: "Icon style", keywords: "icons style phosphor material fluent tabler solar heroicons iconoir hugeicons lucide symbols look filled outline", top: true, tab: "style" },
    { page: "icons", title: "Icon theme for apps", keywords: "app icons theme papirus adwaita breeze spotlight tray notifications", tab: "apps" },
    { page: "icons", title: "Find an icon", keywords: "icon catalogue catalog change swap one single picture file custom own svg png tint", tab: "catalogue" },
    { page: "icons", title: "Picture of your own", keywords: "icon custom own file svg png picture replace", tab: "catalogue" },
    { page: "icons", title: "Tint it like the other icons", keywords: "icon tint colour color own picture", tab: "catalogue" },
    { page: "icons", title: "Changed icons", keywords: "icons changed put back reset swapped", top: true, tab: "changed" },
    { page: "wallpaper", title: "Draw the wallpaper", keywords: "background desktop picture image swww hyprpaper swaybg" },
    { page: "wallpaper", title: "Preview", keywords: "wallpaper background look" },
    { page: "wallpaper", title: "Set the picture for", keywords: "wallpaper each display monitor screen different per" },
    { page: "wallpaper", title: "Picture folder", keywords: "wallpaper folder directory pictures images browse" },
    { page: "wallpaper", title: "Pictures", keywords: "wallpaper choose pick thumbnails gallery" },
    { page: "wallpaper", title: "Picture file", keywords: "wallpaper path image file" },
    { page: "wallpaper", title: "Picture position", keywords: "wallpaper fill fit stretch center centre tile crop" },
    { page: "wallpaper", title: "Background colour", keywords: "wallpaper color solid plain" },
    { page: "wallpaper", title: "Dim the wallpaper", keywords: "darker dark dim wallpaper" },
    { page: "wallpaper", title: "Change the picture", keywords: "slideshow rotate cycle every minutes wallpaper random" },
    { page: "wallpaper", title: "Slide on workspace switch", keywords: "parallax wallpaper move slide workspace switch effect" },
    { page: "wallpaper", title: "Slide distance", keywords: "parallax wallpaper amount strength distance zoom" },
    { page: "wallpaper", title: "Workspaces across the picture", keywords: "parallax wallpaper workspaces count number" },
    { page: "wallpaper", title: "Slide direction", keywords: "parallax wallpaper horizontal vertical direction sideways" },
    { page: "wallpaper", title: "Shuffle", keywords: "random slideshow order wallpaper" },
    { page: "wallpaper", title: "Pause on battery", keywords: "slideshow battery power save wallpaper" },

    // Sound
    { page: "sound", title: "Volume", keywords: "sound audio speaker loudness mute output" },
    { page: "sound", title: "Mute", keywords: "silence quiet sound off audio" },
    { page: "sound", title: "Output device", keywords: "speakers headphones hdmi bluetooth audio output default sink" },
    { page: "sound", title: "Output port", keywords: "speakers headphones jack line out connector port analog" },
    { page: "accessibility", title: "Balance", keywords: "left right channel stereo pan speaker hearing", tab: "hearing" },
    { page: "sound", title: "Play a test sound", keywords: "test speakers left right check sound working" },
    { page: "sound", title: "Input device", keywords: "microphone mic headset recording audio input default source" },
    { page: "sound", title: "Input port", keywords: "microphone headset jack line in connector port" },
    { page: "sound", title: "Microphone volume", keywords: "mic level gain input recording loudness" },
    { page: "sound", title: "Mute microphone", keywords: "mic silence input recording off" },
    { page: "sound", title: "Test the microphone", keywords: "mic record play back check working hear myself" },
    // Ringtones
    { page: "ringtones", title: "Ringtones", keywords: "ringtone tone sound effects chime notification sound alert", top: true, tab: "sounds" },
    { page: "ringtones", title: "Sounds", keywords: "ringtones on off silence all tones mute", tab: "sounds" },
    { page: "ringtones", title: "Ringtone volume", keywords: "ringtones loudness tone how loud", tab: "sounds" },
    { page: "ringtones", title: "Sound pack", keywords: "glass wood bubbles bells kalimba aurora marimba piano chimes harp flute digital theme style tones pack", tab: "sounds" },
    { page: "ringtones", title: "Hear a sound", keywords: "notification sound tone ding message preview listen try", tab: "sounds" },
    { page: "ringtones", title: "Ringtone for", keywords: "ringtone ringtones alarm timer reminder long ring wake up gentle bright playful dreamy groove bold", tab: "ringtones" },
    { page: "ringtones", title: "Alert sound for", keywords: "alert sounds chime library notification message tone single sound", tab: "alerts" },
    { page: "ringtones", title: "Taps in the interface", keywords: "click tap ui sound keyboard feedback", tab: "events" },
    { page: "ringtones", title: "Your sound file", keywords: "own file custom ringtone mp3 ogg wav flac", tab: "events" },
    { page: "ringtones", title: "App name", keywords: "app own tone per app telegram chat notification", tab: "events" },
    { page: "ringtones", title: "App tone", keywords: "app own tone per app chat notification sound", tab: "events" },
    { page: "ringtones", title: "Alarm time", keywords: "alarm clock wake up morning new alarm add", tab: "alarms" },
    { page: "ringtones", title: "Alarm label", keywords: "alarm name label wake up", tab: "alarms" },
    { page: "ringtones", title: "Alarm tone", keywords: "alarm sound ringtone wake", tab: "alarms" },
    { page: "ringtones", title: "Grow louder over", keywords: "alarm gentle rising volume fade in crescendo", tab: "alarms" },
    { page: "ringtones", title: "Snooze for", keywords: "alarm snooze minutes later", tab: "alarms" },
    { page: "ringtones", title: "Stop ringing after", keywords: "alarm timer ring how long stop give up", tab: "alarms" },
    { page: "ringtones", title: "Quiet in Do Not Disturb", keywords: "silent mute sounds tones quiet", tab: "quiet" },
    { page: "ringtones", title: "Quiet while an app is full screen", keywords: "game film movie fullscreen silent", tab: "quiet" },
    { page: "ringtones", title: "Quiet hours", keywords: "silent night sleep no sounds mute schedule", tab: "quiet" },
    { page: "ringtones", title: "Quiet from", keywords: "quiet hours start time night", tab: "quiet" },
    { page: "ringtones", title: "Quiet until", keywords: "quiet hours end time morning", tab: "quiet" },
    { page: "sound", title: "Restart the sound system", keywords: "pipewire wireplumber pulseaudio fix no sound dummy output broken restart sound card profile alsa" },

    // Display
    { page: "display", title: "Arrangement", keywords: "monitor screen displays position layout drag multiple place" },
    { page: "display", title: "Display to set up", keywords: "monitor screen pick choose which" },
    { page: "display", title: "Use this display", keywords: "monitor screen turn off disable enable on" },
    { page: "display", title: "Resolution", keywords: "monitor screen size pixels mode 1080p 1440p 4k" },
    { page: "display", title: "Refresh rate", keywords: "hz 60 120 144 165 smooth monitor mode" },
    { page: "display", title: "Scale", keywords: "zoom hidpi text size bigger fractional" },
    { page: "display", title: "Rotation", keywords: "rotate portrait landscape transform flip upside down" },
    { page: "display", title: "Variable refresh rate", keywords: "vrr adaptive sync freesync gsync tearing games" },
    { page: "display", title: "10-bit colour", keywords: "bit depth color hdr gradient banding" },
    { page: "display", title: "Mirror", keywords: "duplicate same picture projector clone" },
    { page: "display", title: "Brightness", keywords: "screen display monitor backlight dim ddc external each ddcutil" },
    { page: "accessibility", tab: "colour", title: "Turn on night light", keywords: "warm blue light filter hyprsunset evening eye strain redshift temperature" },
    { page: "accessibility", tab: "colour", title: "Night light schedule", keywords: "night light time evening automatic from to" },
    { page: "accessibility", tab: "colour", title: "Night light turns on at", keywords: "night light start time evening" },
    { page: "accessibility", tab: "colour", title: "Night light turns off at", keywords: "night light end time morning" },
    { page: "accessibility", tab: "colour", title: "Warmth", keywords: "night light color temperature kelvin orange" },

    // Notifications
    { page: "notifications", title: "Hide Mako's own banners", keywords: "mako duplicate twice banner popup" },
    { page: "notifications", title: "Do Not Disturb schedule", keywords: "dnd quiet night silent mute schedule" },
    { page: "notifications", title: "Schedule starts at", keywords: "dnd quiet time start night" },
    { page: "notifications", title: "Schedule ends at", keywords: "dnd quiet time end morning midnight" },
    { page: "notifications", title: "Mute an app", keywords: "muted apps mute silence block application app notifications banner", top: true, tab: "muted" },

    // Control Centre
    { page: "controlcentre", title: "Names under the buttons", keywords: "labels text words tiles toggles customise customize edit order parts arrange move hide add remove layout quick night light mute lock" },
    { page: "controlcentre", title: "Large media card", keywords: "music artwork blur cover player" },
    { page: "controlcentre", title: "Caffeine turns itself off after", keywords: "caffeine sleep idle inhibit stay awake timer" },
    { page: "controlcentre", title: "Record clipboard history", keywords: "clipboard copy paste history privacy password record" },

    // Keyboard (the shortcuts are the embedded KeybindingsPage)
    { page: "keyboard", title: "Add an input language", keywords: "keyboard layout language input source add search dvorak azerty qwertz colemak phonetic arabic indonesian german french japanese" },
    { page: "keyboard", title: "Layout variant", keywords: "keyboard layout variant dead keys intl international dvorak azerty phonetic" },
    { page: "keyboard", title: "Add an input method", keywords: "fcitx fcitx5 ime input method chinese pinyin japanese mozc korean hangul vietnamese unikey" },
    { page: "keyboard", title: "System language", keywords: "locale language translation menus apps localectl lang region" },
    { page: "keyboard", title: "Formats", keywords: "region locale date time number currency money measurement paper first day week" },
    { page: "keyboard", title: "Remember the layout for each window", keywords: "per window keyboard layout memory switch app language" },
    { page: "keyboard", title: "Layout on the Island", keywords: "keyboard indicator code icon flag island pill" },
    { page: "keyboard", title: "Try your keyboard", keywords: "test typing field try keys accents" },
    { page: "keyboard", title: "Special characters", keywords: "symbols emoji accents copy euro degree arrow greek maths character map" },
    { page: "keyboard", title: "Spell checking", keywords: "dictionary hunspell spelling spellcheck" },
    { page: "accessibility", tab: "typing", title: "Repeat rate", keywords: "key repeat speed typing hold characters per second" },
    { page: "accessibility", tab: "typing", title: "Repeat delay", keywords: "key repeat wait typing hold delay" },
    { page: "keyboard", title: "Num Lock at start", keywords: "numlock numpad number keys boot start" },
    { page: "keyboard", title: "Caps Lock key", keywords: "capslock escape ctrl control remap swap" },
    { page: "keyboard", title: "Alt and Super keys", keywords: "swap alt super windows command mac remap xkb altwin" },
    { page: "keyboard", title: "Ctrl keys", keywords: "swap ctrl control caps alt remap xkb emacs" },
    { page: "keyboard", title: "Compose key", keywords: "accents special characters compose multi key alt menu" },
    { page: "keyboard", title: "Switch layout with", keywords: "language switch shortcut alt shift super space toggle layout" },
    { page: "keyboard", title: "Reset typing options", keywords: "default restore clear keyboard typing" },
    { page: "keyboard", title: "Key tester", keywords: "test keys pressed broken stuck key code keyboard check", top: true, tab: "practice" },
    { page: "keyboard", title: "Typing speed test", keywords: "wpm words per minute typing practice speed accuracy test chart", top: true, tab: "practice" },
    { page: "keyboard", title: "Cheat sheet", keywords: "shortcut list all shortcuts keybindings overview hyprland binds modifier super", top: true, tab: "shortcuts" },
    { page: "keyboard", title: "Keyboard shortcuts", keywords: "keybindings hotkeys bind super key spotlight dashboard control centre", top: true, tab: "shortcuts" },
    { page: "keyboard", title: "Which terminal", keywords: "open terminal console shell kitty foot alacritty ghostty konsole shortcut", tab: "shortcuts" },
    { page: "keyboard", title: "Open an app with a shortcut", keywords: "application launch start key bind browser files program", top: true, tab: "shortcuts" },
    { page: "keyboard", title: "Media and brightness keys", keywords: "volume xf86 multimedia play pause next mute function fn keys", top: true, tab: "shortcuts" },
    { page: "keyboard", title: "Use suggested", keywords: "default shortcuts suggested" },

    // Mouse & Touchpad
    { page: "pointer", title: "Mouse speed", keywords: "pointer cursor sensitivity fast slow mouse each device own settings gaming" },
    { page: "pointer", title: "Mouse acceleration", keywords: "accel flat adaptive pointer mouse" },
    { page: "pointer", title: "Mouse scroll speed", keywords: "wheel scroll factor mouse" },
    { page: "pointer", title: "Natural scrolling (mouse)", keywords: "reverse scroll direction wheel mouse" },
    { page: "pointer", title: "More touchpad options", keywords: "advanced touchpad scroll speed fingers middle button clickfinger" },
    { page: "pointer", title: "Left-handed mouse", keywords: "swap buttons left right primary mouse" },
    { page: "pointer", title: "Focus follows mouse", keywords: "hover focus window click to focus pointer" },
    { page: "pointer", title: "Reset mouse options", keywords: "default restore clear mouse" },
    { page: "pointer", title: "Tap to click", keywords: "touchpad trackpad tap click" },
    { page: "pointer", title: "Tap and drag", keywords: "touchpad trackpad drag tap" },
    { page: "pointer", title: "Natural scrolling (touchpad)", keywords: "reverse scroll direction touchpad trackpad two finger" },
    { page: "pointer", title: "Ignore touchpad while typing", keywords: "palm rejection disable while typing touchpad trackpad" },
    { page: "pointer", title: "Touchpad scroll speed", keywords: "scroll factor touchpad trackpad two finger" },
    { page: "pointer", title: "Click by number of fingers", keywords: "clickfinger right click two finger three finger touchpad trackpad" },
    { page: "pointer", title: "Middle button emulation", keywords: "middle click both buttons touchpad trackpad mouse" },
    { page: "pointer", title: "Reset touchpad options", keywords: "default restore clear touchpad trackpad" },
    { page: "pointer", title: "Drag lock", keywords: "touchpad trackpad drag lift finger sticky" },
    { page: "pointer", title: "Two- and three-finger taps", keywords: "tap button map right click middle click touchpad trackpad lrm lmr" },
    { page: "pointer", title: "Three-finger drag", keywords: "drag 3fg four fingers touchpad trackpad move windows" },
    { page: "pointer", title: "Fingers for gestures", keywords: "gesture three four fingers touchpad trackpad" },
    { page: "pointer", title: "Swipe left or right", keywords: "gesture workspace swipe switch touchpad trackpad" },
    { page: "pointer", title: "Swipe up", keywords: "gesture control centre spotlight dashboard swipe touchpad" },
    { page: "pointer", title: "Swipe down", keywords: "gesture notifications swipe touchpad" },
    { page: "pointer", title: "Pinch", keywords: "gesture zoom magnify fullscreen pinch touchpad" },
    { page: "pointer", title: "Swipe distance", keywords: "gesture workspace swipe distance length fine tuning" },
    { page: "pointer", title: "Swipe needed to switch", keywords: "gesture cancel ratio snap back fine tuning" },
    { page: "pointer", title: "Flick speed", keywords: "gesture flick fast swipe speed force" },
    { page: "pointer", title: "Invert swipe direction", keywords: "gesture reverse direction swipe" },
    { page: "pointer", title: "Turn off all gestures", keywords: "gesture reset disable" },
    { page: "pointer", title: "New workspace at the end", keywords: "gesture swipe create new workspace last" },
    { page: "pointer", title: "Swipe past several workspaces", keywords: "gesture swipe forever long several workspaces" },
    { page: "accessibility", tab: "vision", title: "Cursor size", keywords: "pointer cursor big small large size accessibility" },
    { page: "accessibility", tab: "vision", title: "Hide the cursor while typing", keywords: "cursor pointer hide keyboard typing" },
    { page: "accessibility", tab: "vision", title: "Hide when not moved", keywords: "cursor pointer hide inactive timeout idle" },
    { page: "accessibility", tab: "vision", title: "Find my cursor now", keywords: "find locate cursor pointer big shake where" },
    { page: "pointer", title: "Reset cursor theme", keywords: "cursor theme default restore" },
    { page: "pointer", title: "Clear the test", keywords: "test mouse buttons double click scroll trail try" },

    // Date & Time
    { page: "datetime", title: "Clock preview", keywords: "clock island look example", top: true, tab: "clock" },
    { page: "datetime", title: "Time format", keywords: "12 hour 24 hour am pm clock military" },
    { page: "datetime", title: "Clock separator", keywords: "time format dot colon 12.15 12:15 hour minute clock" },
    { page: "datetime", title: "Show seconds", keywords: "seconds clock island tick" },
    { page: "datetime", title: "Date on the Island", keywords: "date format day month year weekday iso numeric" },
    { page: "datetime", title: "Week starts on", keywords: "first day week monday sunday calendar" },
    { page: "datetime", title: "Week numbers", keywords: "calendar week number iso" },
    { page: "datetime", title: "World clocks in the calendar", keywords: "world clock calendar other cities time zones" },
    { page: "datetime", title: "Time zone", keywords: "timezone zone utc offset gmt current" },
    { page: "datetime", title: "Set the time automatically", keywords: "ntp network time sync timesyncd chrony automatic internet" },
    { page: "datetime", title: "Change the time zone", keywords: "timezone zone city country region travel utc" },
    { page: "datetime", title: "Date to set", keywords: "date manual set day month year" },
    { page: "datetime", title: "Time to set", keywords: "time manual set hour minute clock" },
    { page: "datetime", title: "Add a world clock", keywords: "world clock city other time zone add travel" },

    // Power
    { page: "power", title: "Power mode", keywords: "profile performance balanced saver eco battery speed" },
    { page: "power", title: "Battery status", keywords: "battery charge percent health energy time remaining status", top: true, tab: "battery" },
    { page: "power", title: "Power saver on battery", keywords: "automatic power saver eco unplugged charger battery save" },
    { page: "power", title: "Power saver below", keywords: "automatic power saver eco low battery percent level" },
    { page: "power", title: "Low battery notice", keywords: "warning alert notification low battery empty critical" },
    { page: "power", title: "Notify at", keywords: "low battery level percent warning notification" },
    { page: "power", title: "Fully charged notice", keywords: "full charged battery notification unplug charger" },
    { page: "power", title: "Send a test notice", keywords: "test notification notify-send battery" },
    { page: "power", title: "Lock the screen", keywords: "idle lock automatic away timeout minutes inactive" },
    { page: "power", title: "Turn the screens off", keywords: "idle dpms screen off display blank timeout minutes" },
    { page: "power", title: "Go to sleep", keywords: "idle suspend sleep automatic timeout minutes" },
    { page: "power", title: "Sleep only on battery", keywords: "idle suspend sleep battery charger plugged desktop" },
    { page: "lockscreen", title: "Lock before sleep", keywords: "lock suspend sleep resume secure" },

    // Lock Screen
    { page: "lockscreen", title: "Use DynoShell lock screen", keywords: "lock screen lockscreen password login hyprlock macos secure away" },
    { page: "lockscreen", title: "Lock shortcut", keywords: "lock screen shortcut keys super l keyboard" },
    { page: "lockscreen", title: "Lock now", keywords: "lock screen now test try" },

    // System Info
    { page: "about", tab: "computer", title: "System information", keywords: "this computer about computer pc laptop os kernel cpu processor gpu graphics memory ram disk storage uptime hostname device name", top: true },

    // Weather
    { page: "weather", title: "Location", keywords: "city place where" },
    { page: "weather", title: "Country code", keywords: "country region iso" },
    { page: "weather", title: "Temperature", keywords: "celsius fahrenheit degrees unit" },
    { page: "weather", title: "Wind speed", keywords: "kmh mph knots unit" },

    // Animation
    { page: "appearance", title: "Enable animations", keywords: "motion transitions on off", tab: "motion" },
    { page: "accessibility", title: "Reduced motion", keywords: "accessibility less movement animation", tab: "motion" },
    { page: "accessibility", title: "Accessibility", keywords: "a11y vision hearing low vision blind deaf motor zoom magnifier", top: true, tab: "vision" },
    { page: "accessibility", title: "Screen zoom", keywords: "magnifier magnify zoom bigger enlarge low vision accessibility", tab: "vision" },
    { page: "accessibility", title: "Shortcut zoom level", keywords: "magnifier zoom shortcut key level", tab: "vision" },
    { page: "accessibility", title: "Keep the cursor centred", keywords: "zoom rigid follow cursor centre center magnifier", tab: "vision" },
    { page: "accessibility", title: "Larger text", keywords: "text size font size bigger large scale readable accessibility", tab: "vision" },
    { page: "accessibility", title: "Bold text", keywords: "bold heavier weight text font readable", tab: "vision" },
    { page: "accessibility", title: "Colour filter", keywords: "color colour blind blindness filter greyscale grayscale invert protanopia deuteranopia tritanopia daltonize shader", tab: "colour" },
    { page: "accessibility", title: "Flash the Island for notifications", keywords: "visual alert flash blink deaf hearing notification sound", tab: "hearing" },
    { page: "appearance", title: "Low resource mode", keywords: "battery performance slow computer light effects", tab: "motion" },
    { page: "appearance", title: "Animation speed", keywords: "faster slower duration", tab: "motion" },
    { page: "appearance", title: "Motion preset", keywords: "spring bounce smooth snappy style", tab: "motion" },

    // Shadows
    { page: "appearance", title: "Enable shadows", keywords: "drop shadow on off", tab: "shadows" },
    { page: "appearance", title: "Shadow colour", keywords: "tint tinted coloured colored black theme accent shadow color", tab: "shadows" },
    { page: "appearance", title: "Shadow style", keywords: "shadow preset soft deep crisp glow side light", tab: "shadows" },
    { page: "appearance", title: "Opacity", keywords: "shadow strength transparent", tab: "shadows" },
    { page: "appearance", title: "Blur", keywords: "shadow soft radius", tab: "shadows" },
    { page: "appearance", title: "Shape and position", keywords: "advanced shadow spread offset horizontal vertical", tab: "shadows" },
    { page: "appearance", title: "Spread", keywords: "shadow size grow", tab: "shadows" },
    { page: "appearance", title: "Horizontal offset", keywords: "shadow x move", tab: "shadows" },
    { page: "appearance", title: "Vertical offset", keywords: "shadow y move", tab: "shadows" },

    // Hyprland (1.4.0)
    { page: "hyprland", title: "Your Hyprland config", keywords: "hyprland.lua hyprland.conf replace main own take over switch dotfiles", top: true, tab: "config" },
    { page: "hyprland", title: "Go back to the config from before", keywords: "restore undo old hyprland.lua backup previous", top: true, tab: "config" },
    { page: "hyprland", title: "custom.lua", keywords: "your own lines lua write edit extra config file", top: true, tab: "config" },
    { page: "hyprland", title: "Apps that start with Hyprland", keywords: "autostart startup login exec-once launch begin", top: true, tab: "startup" },
    { page: "hyprland", title: "Administrator password window", keywords: "polkit agent root sudo authentication hyprpolkitagent", tab: "startup" },
    { page: "hyprland", title: "Environment variables", keywords: "env nvidia wayland qt gtk path driver electron", top: true, tab: "environment" },
    { page: "hyprland", title: "Variable name", keywords: "environment env add new", top: true, tab: "environment" },
    { page: "hyprland", title: "Variable value", keywords: "environment env change", top: true, tab: "environment" },

    // Backup & Reset
    { page: "config", title: "Profiles", keywords: "preset save apply load configuration" },
    { page: "config", title: "Save current settings as", keywords: "profile name store snapshot" },
    { page: "config", title: "Backup", keywords: "export import file json copy" },
    { page: "config", title: "Reset to defaults", keywords: "factory restore reset clear" },

    // About
    { page: "updates", title: "Updates", keywords: "update upgrade new version check now install", top: true },
    { page: "updates", title: "Update channel", keywords: "stable release main branch nightly" },
    { page: "updates", title: "Check once a day", keywords: "automatic update check daily metered" },
    { page: "updates", title: "Go back", keywords: "rollback downgrade earlier previous version undo update" },
    { page: "about", tab: "dynoshell", title: "About DynoShell", keywords: "version license info", top: true },
    { page: "about", tab: "dynoshell", title: "DynoShell on GitHub", keywords: "developer author made by credits github source code project badges" },
    { page: "about", tab: "dynoshell", title: "All releases", keywords: "release notes changelog whats new what's new versions" }
]

// ---------------------------------------------------------------------------

function groups() {
    return GROUPS.map(function (g) {
        return { id: g.id, label: g.label }
    })
}

function pages() {
    return PAGES.slice()
}

function pageIds() {
    return PAGES.map(function (p) { return p.id })
}

function page(id) {
    for (var i = 0; i < PAGES.length; i++)
        if (PAGES[i].id === id)
            return PAGES[i]

    return null
}

function pagesInGroup(groupId) {
    return PAGES.filter(function (p) { return p.group === groupId })
}

// The pages in the order the sidebar shows them (group by group).
function sidebarOrder() {
    var order = []
    GROUPS.forEach(function (g) {
        pagesInGroup(g.id).forEach(function (p) { order.push(p.id) })
    })
    return order
}

// The page `delta` steps away from `id` in the sidebar, wrapping around
// (keyboard: Ctrl+Page Down / Ctrl+Page Up).
function neighbourPage(id, delta) {
    var order = sidebarOrder()
    if (order.length === 0) return ""

    var at = order.indexOf(canonicalPage(id))
    if (at < 0) at = 0

    var step = Math.round(Number(delta) || 0)
    return order[((at + step) % order.length + order.length) % order.length]
}

// A page id that exists: a current id stays, an old id maps to its new home,
// anything else opens the first page.
function canonicalPage(id) {
    var key = String(id === undefined || id === null ? "" : id)

    if (page(key))
        return key

    if (Object.prototype.hasOwnProperty.call(LEGACY_PAGES, key))
        return LEGACY_PAGES[key]

    return PAGES[0].id
}

// The rows of the Windows group are listed in WindowOptions.js and
// TitleBars.js, with their search words.
var ALL_ENTRIES = ENTRIES.concat(WindowOptions.searchEntries(), TitleBars.searchEntries())

function entries() {
    return ALL_ENTRIES.slice()
}

function words(text) {
    return String(text || "")
        .toLowerCase()
        .replace(/[^a-z0-9\u00c0-\uffff]+/g, " ")
        .split(" ")
        .filter(function (w) { return w !== "" })
}

// Every page is itself searchable by its name.
function searchIndex() {
    var index = []

    PAGES.forEach(function (p) {
        index.push({
            page: p.id,
            title: p.label,
            keywords: p.subtitle,
            top: true
        })
    })

    return index.concat(ALL_ENTRIES)
}

// Matches when every typed word starts a word of the title, the page name or
// the keywords. Better matches (the title starts with the text, the whole text
// is in the title) come first; then shorter titles; then the catalogue order.
// Returns [{ page, pageLabel, title, top }], at most `limit`.
function search(query, limit) {
    var typed = words(query)
    var max = limit > 0 ? limit : 8

    if (typed.length === 0)
        return []

    var wanted = typed.join(" ")
    var found = []
    var order = 0

    searchIndex().forEach(function (entry) {
        var owner = page(entry.page)
        var titleWords = words(entry.title)
        var allWords = titleWords
            .concat(words(owner.label))
            .concat(words(entry.keywords))

        var matches = typed.every(function (t) {
            return allWords.some(function (w) { return w.indexOf(t) === 0 })
        })

        order++

        if (!matches)
            return

        var title = titleWords.join(" ")
        var score = 3

        if (title === wanted)
            score = 0
        else if (title.indexOf(wanted) === 0)
            score = 1
        else if (title.indexOf(wanted) >= 0)
            score = 2

        found.push({ score: score, length: title.length, order: order, entry: entry, owner: owner })
    })

    found.sort(function (a, b) {
        if (a.score !== b.score)
            return a.score - b.score

        // Equal title matches: the shorter title is the closer one. Matches that
        // only came from keywords keep the catalogue order.
        if (a.score < 3 && a.length !== b.length)
            return a.length - b.length

        return a.order - b.order
    })

    return found.slice(0, max).map(function (f) {
        var result = {
            page: f.entry.page,
            pageLabel: f.owner.label,
            title: f.entry.title,
            top: f.entry.top === true
        }

        // The tab that holds a `top` entry, only where one is named.
        if (f.entry.tab)
            result.tab = f.entry.tab

        return result
    })
}
