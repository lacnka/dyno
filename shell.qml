//@ pragma UseQApplication
import Quickshell
import QtQuick
import Quickshell.Io
import "components/settings"
import "components"
import "components/services"
import Quickshell.Wayland
import "components/theme"
import "components/popup"
import "components/notifications"
import "components/lock"
import "components/wallpaper"
import "components/windows"
import "components/data/IpcRoutes.js" as IpcRoutes
import "components/data/TimeDate.js" as TimeDate
import "components/data/TitleBars.js" as TitleBars
import "components/data/WindowModes.js" as WindowModes
import "components/theme/Glass.js" as Glass


PanelWindow {
    id: panel

    property bool settingsWindowOpen: false
    // Something can have been installed since the last time.
    onSettingsWindowOpenChanged: if (panel.settingsWindowOpen) capabilityBackend.refresh()

    // The preferences are read, and are the person's. Before that they are the
    // defaults: a manager that starts with those writes files for Hyprland, and
    // sends it things, that nobody chose. A settings file that cannot be read
    // leaves those files as they are.
    readonly property bool preferencesReady: appSettings.settled && !configBackend.saveBlocked

    // Open already: it comes to this workspace and to the front.
    function openSettings() {
        if (panel.settingsWindowOpen)
            settingsPlace.show()
        else
            panel.settingsWindowOpen = true
    }

    // Active popup state
    property string activePopup: ""

    focusable:
    activePopup !== ""
    || island.wifiPasswordDialogOpen

    anchors {
        top: true
        left: true
        right: true
    }

    // Window includes space for the global shadow.
    // (The offset of the settings, not island.y, which moves while the Island
    // turns into a notch.)
    implicitHeight: appSettings.topOffset + island.implicitHeight + appSettings.shadowBottomExtent

    color: "transparent"

    // Popups with a text field take the keyboard exclusively. Every other open
    // popup takes it on demand (after a click) so Escape can close it; with no
    // popup open the shell never holds the keyboard.
    readonly property bool keyboardExclusive:
        activePopup === "input-keyboard"
        || activePopup === "spotlight"
        || island.wifiPasswordDialogOpen
        || island.calendarEditorOpen

    WlrLayershell.keyboardFocus:
        keyboardExclusive
        ? WlrKeyboardFocus.Exclusive
        : activePopup !== "" || island.trayMenuOpen
          ? WlrKeyboardFocus.OnDemand
          : WlrKeyboardFocus.None

    // Escape closes whichever popup is open, or the menu of a tray icon. The
    // Calendar's reminder form goes first, and in Spotlight a running command is
    // stopped first (R67; handled here, because a Shortcut gets the key before
    // any text field does).
    Shortcut {
        sequence: "Escape"
        enabled: panel.activePopup !== "" || island.trayMenuOpen

        onActivated: {
            if (island.trayMenuOpen)
                island.closeTrayMenu()
            else if (island.calendarEditorOpen)
                island.closeCalendarEditor()
            else if (panel.activePopup !== "spotlight" || !commandBackend.stop())
                panel.closePopup()
        }
    }

    // Opens a popup, or closes it when it is the open one: the module row, the
    // pills, shortcuts and IPC all come here. The module row opens with it,
    // because without it the popup cannot show, yet would still grab the pointer.
    function togglePopup(id) {
        const opening = panel.activePopup !== id

        if (opening && !island.moduleOpen)
            island.openModules()

        panel.activePopup = opening ? id : ""
    }

    function closePopup() {
        panel.activePopup = ""
        island.closeModules()
    }

    // What the lock screen waits for: also a banner, which would stay for
    // seconds, and the menu of a tray icon (R75).
    function closeAll() {
        panel.closePopup()
        island.closeTrayMenu()
        notificationBackend.closeBanner()
    }

    // While a popup is open DynoShell owns the pointer and the keyboard: no
    // application receives clicks or keys. The first click outside DynoShell's
    // windows closes the popups and hands input back to the active
    // application (that click is consumed by the compositor).
    PopupInputGrab {

        windows: [panel]
        exclusiveKeyboard: panel.keyboardExclusive

        wanted: panel.activePopup !== "" || island.wifiPasswordDialogOpen || island.trayMenuOpen

        onDismissed: {
            island.closeTrayMenu()
            panel.closePopup()
        }
    }

    exclusionMode: ExclusionMode.Ignore

    // =================================
    // WINDOW INPUT MASK
    // =================================

    // The window takes clicks only where one of these is; everywhere else they
    // go to the application below.
    mask: Region {
        id: inputMask

        // While a popup opens, is open or closes: the whole surface.
        Region { item: island.popupSurfaceInputActive ? island.surfaceInputRegion : null }

        // The resting island, or the module row.
        Region { item: !island.moduleOpen ? island.idleHoverInputRegion : null }

        Region { item: island.moduleOpen ? island.moduleHoverInputRegion : null }

        // The pills beside the resting island.
        Region { item: island.workspacePillShown ? island.workspacePillItem : null }

        Region { item: island.windowPillShown ? island.windowPillItem : null }

        Region { item: island.clockPillShown ? island.clockPillItem : null }

        Region { item: island.waveformPillShown ? island.waveformPillItem : null }

        Region {
            item: !island.moduleOpen && !island.pillsTucked && island.systemTrayReady && island.systemTrayHasItems
                ? island.systemTrayInputRegion : null
        }

        Region {
            item: !island.moduleOpen && !island.pillsTucked && island.systemTrayReady && island.notificationCentreHasNotifications
                ? island.notificationCentreInputRegion : null
        }

        // The menu of a tray icon, and a notification banner.
        Region { item: island.trayMenuOpen ? island.trayMenuInputRegion : null }

        Region { item: island.bannerShown ? island.bannerInputRegion : null }
    }

    // =================================
    // COMMAND-LINE CONTROL (qs ipc)
    // =================================
    //
    //   qs ipc call island toggle spotlight     (dashboard, spotlight, calendar,
    //                                            weather, power, input, control-centre,
    //                                            notifications)
    //   qs ipc call island close
    //   qs ipc call island settings
    //   qs ipc call toggles dnd | caffeine | screenshot | recording
    //   qs ipc call pointer find                (Find my cursor)
    //   qs ipc call brightness up | down        (every screen, external monitors too)
    //   qs ipc call lock lock                   (DynoShell lock screen, or the
    //                                            lock command while it is off)
    //
    // Bind these in Hyprland, e.g.
    //   bind = SUPER, space, exec, qs ipc call island toggle spotlight

    IpcHandler {
        target: "island"

        function toggle(popup: string): void {
            const id = IpcRoutes.resolvePopup(popup)

            if (id === "") {
                console.warn("[Ipc] Unknown popup:", popup, "- expected one of:", IpcRoutes.names().join(", "))
                return
            }

            panel.togglePopup(id)
        }

        function close(): void {
            panel.activePopup = ""
            island.closeModules()
        }

        function settings(): void {
            panel.openSettings()
        }
    }

    // (Declared before the preferences: every bool/int/real/string property
    // after the preferences block is read as a preference by the checks.)
    // The first screen copy of a session can start too late for the lock (the
    // compositor refuses copies once locked), so one copy is made in advance,
    // once, while the lock screen is enabled, and dropped again.
    Loader {
        id: screencopyWarmUp

        property bool done: false

        active: userPreferences.lockScreenEnabled && !done && Quickshell.screens.length > 0
        asynchronous: true
        visible: false

        sourceComponent: ScreencopyView {
            captureSource: Quickshell.screens[0]
            live: false
        }

        onLoaded: Qt.callLater(() => screencopyWarmUp.done = true)
    }

    // There is deliberately no "unlock": only the password unlocks.
    IpcHandler {
        target: "lock"

        function lock(): void {
            lockScreenManager.lock()
        }

        function isLocked(): bool {
            return lockScreenManager.active
        }
    }

    IpcHandler {
        target: "toggles"

        function dnd(): void {
            controlCentreManager.toggleQuickDnd()
        }

        function caffeine(): void {
            controlCentreManager.toggleQuickCaffeine()
        }

        function screenshot(): void {
            controlCentreManager.captureQuickScreenshot()
        }

        function recording(): void {
            controlCentreManager.toggleQuickRecording()
        }

        function darkmode(): void {
            userPreferences.appearanceMode = userPreferences.appearanceMode === "light" ? "dark" : "light"
        }
    }

    //   qs ipc call pointer find   (cursor big for a moment: "Find my cursor")
    IpcHandler {
        target: "pointer"

        function find(): void {
            inputOptionsBackend.findCursor()
        }

        //   qs ipc call pointer zoom   (zoom in around the cursor, or back out)
        function zoom(): void {
            inputOptionsBackend.toggleZoom()
        }
    }

    //   qs ipc call brightness up | down     (every screen, 5 % from where it is)
    //   qs ipc call brightness set 60
    IpcHandler {
        target: "brightness"

        function up(): void {
            levelsBackend.stepBrightness(5)
        }

        function down(): void {
            levelsBackend.stepBrightness(-5)
        }

        function set(percent: int): void {
            levelsBackend.setBrightness(percent)
        }
    }

    //   qs ipc call media play | next | previous
    IpcHandler {
        target: "media"

        function play(): void {
            mediaBackend.togglePlayback()
        }

        function next(): void {
            mediaBackend.next()
        }

        function previous(): void {
            mediaBackend.previous()
        }
    }

    //   qs ipc call windows gaming   (effects off for a game, or back on)
    //   qs ipc call windows saver
    IpcHandler {
        target: "windows"

        function gaming(): void {
            windowModes.toggle("gaming")
        }

        function saver(): void {
            windowModes.toggle("saver")
        }
    }

    // =================================
    // PERSISTENT USER PREFERENCES
    // =================================

    // Preferences live outside the source tree so upgrades never touch them:
    //   $XDG_CONFIG_HOME/dynoshell/settings.json  (default ~/.config/dynoshell)
    readonly property string configDirectory:
        (Quickshell.env("XDG_CONFIG_HOME") || (Quickshell.env("HOME") + "/.config"))
        + "/dynoshell"

    // Creates the directory and, once, copies the settings.json that older
    // builds wrote next to shell.qml. The file is opened only afterwards.
    Command {
        id: configPrepare

        command: [
            "sh", "-c",
            'mkdir -p "$1"; [ -f "$1/settings.json" ] || cp "$2" "$1/settings.json" 2>/dev/null; exit 0',
            "sh",
            panel.configDirectory,
            Quickshell.shellPath("settings.json")
        ]

        running: true

        onExited: preferencesFile.path = panel.configDirectory + "/settings.json"
    }

    // Writes are debounced (a slider drag changes a value many times a
    // second) and FileView replaces the file atomically.
    Timer {
        id: preferencesSaveTimer

        interval: 400
        repeat: false

        // Never overwrite a newer or unreadable file (see ConfigManager).
        onTriggered: {
            if (!configBackend.saveBlocked)
                preferencesFile.writeAdapter()
        }
    }

    FileView {
        id: preferencesFile

        // Set by configPrepare once the directory exists.
        path: ""

        atomicWrites: true

        onAdapterUpdated: preferencesSaveTimer.restart()

        onLoaded: {
            configBackend.fileLoaded(preferencesFile.text())
            Qt.callLater(() => appSettings.settled = true)
        }

        // First run: write the defaults so the file exists. Any other
        // failure leaves the file alone (copied to .bak, saving disabled).
        onLoadFailed: error => {
            if (error === FileViewError.FileNotFound) {
                configBackend.firstRun()
                preferencesSaveTimer.restart()
            } else {
                configBackend.loadFailed(String(error))
            }

            Qt.callLater(() => appSettings.settled = true)
        }

        onSaveFailed: error => {
            console.warn("[Settings]", "Unable to save preferences:", error)
        }

        JsonAdapter {
            id: userPreferences

            // 0 = the file has no version (written before 0.3); raised to the
            // current version by ConfigManager after migrating.
            property int schemaVersion: 0
            property string osLogoId: "cachyos"
            property string iconStyle: "lucide"
            property string iconOverridesJson: "{}"
            property string appIconTheme: ""

            // Ringtones (R63).
            property bool soundsEnabled: true
            property string soundPack: "glass"
            property int soundVolume: 70
            property string soundEventsJson: "{}"
            property string soundAppTonesJson: "{}"
            property bool soundUiClicks: false
            property bool soundDndMutes: true
            property bool soundQuietHours: false
            property string soundQuietFrom: "22:00"
            property string soundQuietTo: "07:00"
            property bool soundQuietFullscreen: true
            property string alarmsJson: "[]"
            property int alarmRiseSeconds: 30
            property int alarmSnoozeMinutes: 9
            property int alarmRingMinutes: 10

            property string accentThemeId: "amber"
            property string appearanceMode: "dark"

            // Settings > Appearance: the "custom" theme's colour and the
            // palette options (see PaletteCatalog.themeKey).
            property string customAccentColor: "#4F8CFF"
            property string surfaceTint: "none"
            property string contrastLevel: "standard"
            property string darkSurfaceStyle: "black"

            // =================================
            // GLOBAL SHADOW PREFERENCES
            // =================================

            property bool shadowEnabled: true
            // A colour of ThemeTints.js: the theme's accent at 70 % tint.
            property string shadowColor: "theme~70"

            property real shadowOpacity: 0.28
            property real shadowBlur: 24
            property real shadowSpread: 0

            property real shadowOffsetX: 0
            property real shadowOffsetY: 8

            // Settings > Appearance > Glass (R76).
            property bool glassEnabled: false
            property bool glassPills: true
            property bool glassPopups: true
            property bool glassMenus: true
            property int glassClearness: 40
            property int glassPopupClearness: 40
            property bool glassReadable: true
            property string glassColour: "theme"
            property int glassColourStrength: 0
            property int glassGrain: 0
            property int glassLight: 60
            property int glassLightAngle: 330
            property int glassFarLight: 55
            property int glassRimWidth: 100
            property string glassRimColour: "white"
            property int glassThickness: 50
            property int glassRainbow: 0
            property bool glassXray: false
            property bool glassSolidOnBattery: false
            property string glassOwnLook: ""

            // Settings > Island > Shape (R72).
            property string cornerStyle: "squircle"
            property int cornerSmoothness: 60
            property int popupCornerSize: 100

            property int topOffset: 15
            property int idleWindowGap: 6

            property int dashboardPopupGap: 12
            property int spotlightPopupGap: 12

            property real hoverContentScale: 1.20
            property int hoverContentVerticalInset: 8
            property int dateSpacing: 0

            property bool animationsEnabled: true
            property bool reducedMotion: false
            property bool lowResourceMode: false

            property real motionSpeed: 1.15
            property string motionPreset: "snappy"

            // DynoShell's own lock screen (Settings > Lock Screen). On by default;
            // turned off, "lock" runs the configured command (hyprlock).
            property bool lockScreenEnabled: true

            // Notification schedule and Caffeine timer (Settings > Notifications and Control Centre).
            property bool dndScheduleEnabled: false
            property string dndScheduleStart: "22:00"
            property string dndScheduleEnd: "07:00"
            property int caffeineAutoStopMinutes: 0
            property bool controlCentreMediaLarge: false
            property string controlCentreParts: "media,levels,connections,buttons"
            property string controlCentreButtons: "dnd,caffeine,screenshot,recording,localsend,darkmode"
            property bool controlCentreButtonNames: false
            property string notificationMutedApps: "[]"
            property bool notificationSuppressDaemonBanners: true

            // Weather (Settings > Weather). Neutral default location.
            property string weatherLocationName: "Jakarta, Indonesia"
            property string weatherCountryCode: "ID"
            property string weatherTemperatureUnit: "celsius"
            property string weatherWindSpeedUnit: "kmh"

            // Date & Time (Settings > Date & Time): "." reads 12.15, ":" reads 12:15.
            property string clockSeparator: "."
            property string clockHourFormat: "24"
            property bool clockShowSeconds: false
            property string dateStyle: "short"
            property string calendarFirstDay: "monday"
            property bool calendarWeekNumbers: false
            property bool calendarWorldClocks: true
            property string worldClocksJson: "[]"

            property int dashboardPopupWidth: 460

            property int spotlightPopupWidth: 560
            property int spotlightPopupHeight: 500

            property bool spotlightPopupMatchModuleWidth: true

            property string profilesJson: "{}"
            property string keybindingsJson: "{}"
            property string terminalApp: ""
            property string inputOptionsJson: "{}"
            property string titleBarsJson: "{}"
            property bool windowFadeEnabled: false
            property int windowFadeAmount: 40
            property string settingsWindowJson: "{}"

            // Settings > Display: changed monitors (output -> rule) and the night light.
            property string displaySettingsJson: "{}"

            // Settings > Hyprland (1.4.0).
            property string environmentJson: "[]"
            property string startupAppsJson: "[]"
            property bool adminWindowEnabled: true
            property string hyprlandConfigJson: "{}"
            property bool nightLightEnabled: false
            property string nightLightMode: "always"
            property string nightLightFrom: "20:00"
            property string nightLightTo: "07:00"
            property int nightLightTemperature: 4000

            // Settings > Power: automatic power saver, battery notices and
            // idle actions (all off by default).
            property bool powerSaverOnBattery: false
            property int powerSaverBelow: 0
            property string powerSaverPrevious: ""
            property bool batteryLowNotice: false
            property int batteryLowLevel: 15
            property bool batteryFullNotice: false
            property int idleLockMinutes: 0
            property int idleScreensOffMinutes: 0
            property int idleSleepMinutes: 0
            property bool idleSleepOnBatteryOnly: true
            property bool lockBeforeSleep: false

            // Settings > Wallpaper: drawn by DynoShell when enabled (off by default).
            property bool wallpaperEnabled: false
            property string wallpaperPath: ""
            property string wallpaperFolder: ""
            property string wallpaperFill: "fill"
            property string wallpaperColor: "#101014"
            property int wallpaperSlideshowMinutes: 0
            property real wallpaperDim: 0
            property string wallpaperPerMonitorJson: "{}"
            // Settings > Wallpaper > Parallax (off by default).
            property bool wallpaperParallax: false
            property int wallpaperParallaxAmount: 10
            property int wallpaperParallaxWorkspaces: 10
            property string wallpaperParallaxDirection: "horizontal"

            property bool idleHudEnabled: true
            property bool clipboardRecordingEnabled: true
            property bool keyboardLayoutPerWindow: false
            property string keyboardIndicatorStyle: "both"
            property bool idleMediaMiniEnabled: true
            property bool sidePillsTuckAway: false
            property bool waveformPillEnabled: true
            property bool workspacePillEnabled: true
            property bool workspaceBadgeEnabled: true
            property bool windowPillEnabled: true
            property bool windowPillState: true
            property bool windowPillLayout: true
            property bool windowPillMode: true
            property bool windowPillMinimised: true
            property bool systemTrayEnabled: true
            property bool privacyDotsEnabled: true
            property bool chargeIndicatorEnabled: true
            property string interfaceFont: ""
            property real textScale: 1
            property bool boldText: false
            property bool visualAlert: false
            property string typingResultsJson: "[]"
            property string updateChannel: "stable"
            property bool updateAutoCheck: true
            property bool surfaceOutlineEnabled: false
            property real surfaceOutlineWidth: 1
            property int moduleCloseDelay: 450
            property int popupGap: 12
            property int notificationsPopupWidth: 400
            property int calendarPopupWidth: 360
            property int weatherPopupWidth: 360
            property bool wallpaperShuffle: false
            property bool wallpaperPauseOnBattery: false
            property string wifiSortOrder: "signal"
            property bool wifiHideWeak: false
            property bool bluetoothHideUnnamed: false
            property int idleMediaArtPadding: 3
            property bool mediaAccentEnabled: true
        }
    }

    KeybindingsManager {
        id: keybindingsBackend

        bindingsText: userPreferences.keybindingsJson
        terminal: userPreferences.terminalApp

        configDirectory: panel.configDirectory

        shellQmlPath: Quickshell.shellPath("shell.qml")
        configHome: Quickshell.env("XDG_CONFIG_HOME") || (Quickshell.env("HOME") + "/.config")

        ready: panel.preferencesReady
        ownConfig: hyprlandConfigBackend.ours

        onBindingsEdited: text =>
            userPreferences.keybindingsJson = text
        onTerminalEdited: terminal => userPreferences.terminalApp = terminal
    }

    InputOptionsManager {
        id: inputOptionsBackend

        optionsText: userPreferences.inputOptionsJson

        configDirectory: panel.configDirectory

        ready: panel.preferencesReady

        // Gestures that open a popup call this shell through `qs ipc`.
        ipcPrefix: keybindingsBackend.ipcPrefix

        sessionCursorTheme: Quickshell.env("XCURSOR_THEME") || ""
        sessionCursorSize: Number(Quickshell.env("XCURSOR_SIZE")) || 24

        // Settings > Windows: colours of app windows that follow the theme.
        // Settings > Accessibility: the colour-filter shaders shipped here.
        accentColour: "#" + String(appSettings.popupColors.common.accent).slice(-6)
        shadowColour: "#" + String(appSettings.shadowSettings.baseColor).slice(-6)
        shadowOpacity: appSettings.shadowSettings.color.a
        shaderDirectory: Quickshell.shellPath("assets/shaders")

        modeManager: windowModes
        glass: appSettings.glass.on
        glassXray: appSettings.glass.xray

        onOptionsEdited: text =>
            userPreferences.inputOptionsJson = text
    }

    // Settings > Window Look, title bars and faded colours: DynoShell's own Hyprland plugin.
    TitleBarManager {
        id: titleBarBackend

        readonly property var popup: appSettings.popupColors.common

        ready: panel.preferencesReady
        stored: userPreferences.titleBarsJson
        // A mode that wants nothing dimmed wants nothing faded either.
        fade: userPreferences.windowFadeEnabled && !WindowModes.undimmed(windowModes.overrides) ? userPreferences.windowFadeAmount : 0

        theme: ({ bar: popup.surfaceContainer, idle: popup.surface, text: popup.text, dim: popup.secondaryText,
                  island: appSettings.idleColors.surfaceColor, islandText: appSettings.idleColors.clockColor })
        font: appSettings.fontFamily
        textScale: appSettings.textSize(100) / 100
        doubleTime: Qt.styleHints.mouseDoubleClickInterval
    }

    // Settings > Windows, Automatic: Gaming and Power saver.
    WindowModeManager {
        id: windowModes

        modes: inputOptionsBackend.values.modes || {}
        ready: inputOptionsBackend.ready

        onBattery: powerBackend.runningOnBattery
        percent: powerBackend.batteryPercentage
        saverProfile: powerBackend.activeMode === "eco"
    }

    DisplayManager {
        id: displayBackend

        rulesText: userPreferences.displaySettingsJson
        configDirectory: panel.configDirectory
        monitoring: panel.settingsWindowOpen && settingsWindow.displayWanted

        ready: panel.preferencesReady

        onRulesEdited: text =>
            userPreferences.displaySettingsJson = text
    }

    // Settings > Hyprland: DynoShell as the Hyprland config (1.4.0).
    HyprlandConfigManager {
        id: hyprlandConfigBackend

        preferences: userPreferences
        configDirectory: panel.configDirectory
        scriptPath: Quickshell.shellPath("scripts/hyprland-config.sh")
        ready: panel.preferencesReady
        sending: keybindingsBackend.sending
    }

    //   qs -c dynoshell ipc call hyprland use    (DynoShell's config; asks "Keep this?")
    //   qs -c dynoshell ipc call hyprland back   (the config from before)
    IpcHandler {
        target: "hyprland"

        function use(): void {
            hyprlandConfigBackend.takeOver()
        }

        function back(): void {
            hyprlandConfigBackend.goBack("")
        }
    }

    // =================================
    // WALLPAPER
    // =================================

    // =================================
    // DATE AND TIME
    // =================================

    // Reads the system clock's settings only while Settings > Date & Time is
    // open, and the world clocks' offsets only while that page or the
    // calendar shows them.
    TimeDateManager {
        id: timeDateBackend

        monitoring: panel.settingsWindowOpen && settingsWindow.dateTimeWanted
        clocks: TimeDate.parseClocks(userPreferences.worldClocksJson)
        clocksWanted: timeDateBackend.monitoring
            || (panel.activePopup === "calendar-clock" && appSettings.calendarWorldClockZones.length > 0)
    }

    // Calendar reminders (R55): <config>/reminders.json, one timer to the
    // next alert, shown as normal notifications.
    ReminderManager {
        id: reminderBackend

        configDirectory: panel.configDirectory

        // Only once the config directory exists (see configPrepare).
        ready: preferencesFile.path !== ""
        locked: lockScreenManager.active
        clockFormat: appSettings.clockFormat
    }

    // Off by default; while off no window, picture or timer exists.
    WallpaperManager {
        id: wallpaperBackend

        turnedOn: userPreferences.wallpaperEnabled
        path: userPreferences.wallpaperPath
        folder: userPreferences.wallpaperFolder
        slideshowMinutes: userPreferences.wallpaperSlideshowMinutes
        shuffle: userPreferences.wallpaperShuffle
        pauseOnBattery: userPreferences.wallpaperPauseOnBattery
        runningOnBattery: powerBackend.runningOnBattery
        perScreenText: userPreferences.wallpaperPerMonitorJson
        browsing: panel.settingsWindowOpen && settingsWindow.wallpaperWanted
    }

    WallpaperLayer {
        turnedOn: userPreferences.wallpaperEnabled
        manager: wallpaperBackend
        fillName: userPreferences.wallpaperFill
        backgroundColor: userPreferences.wallpaperColor
        dim: userPreferences.wallpaperDim
        animate: appSettings.motion.global.motionEnabled
        parallax: userPreferences.wallpaperParallax
        parallaxAmount: userPreferences.wallpaperParallaxAmount
        parallaxWorkspaces: userPreferences.wallpaperParallaxWorkspaces
        parallaxDirection: userPreferences.wallpaperParallaxDirection
    }

    UpdateManager {
        id: updateBackend

        preferences: userPreferences
        locked: lockScreenManager.active
        fullscreen: fullscreenWatcher.fullscreen
    }

    //   qs ipc call updates show | check | install | back     (install: only what Settings > Updates has ready)
    IpcHandler {
        target: "updates"

        function show(): void {
            settingsWindow.openPage("updates", "")
            panel.openSettings()
        }

        function check(): void {
            updateBackend.checkNow()
        }

        function install(): void {
            updateBackend.installNow("now")
        }

        function back(): void {
            updateBackend.goBack(1)
        }

        function refresh(): void {
            updateBackend.refresh()
        }
    }

    // One look at the window in front for everything that waits or stays quiet.
    FullscreenWatcher {
        id: fullscreenWatcher
    }

    NightLightManager {
        id: nightLightBackend

        turnedOn: userPreferences.nightLightEnabled
        mode: userPreferences.nightLightMode
        from: userPreferences.nightLightFrom
        to: userPreferences.nightLightTo
        temperature: userPreferences.nightLightTemperature
    }

    ConfigManager {
        id: configBackend

        preferences: userPreferences

        onExportReady: text => exportFile.setText(text)

        onBackupRequested: {
            if (preferencesFile.path !== "")
                settingsBackup.running = true
        }
    }

    // Copy of the settings file taken before a migration or a repair.
    Process {
        id: settingsBackup

        command: ["sh", "-c", "[ -f \"$1\" ] && cp -p \"$1\" \"$1.bak\"; exit 0", "sh", preferencesFile.path]
    }

    // Release label shown in Settings > About; the VERSION file is the single
    // source (scripts/install.sh and scripts/package.sh read it too).
    FileView {
        id: versionFile

        path: Quickshell.shellPath("VERSION")
    }

    // Export target; import reads import.json from the same directory.
    FileView {
        id: exportFile

        // Only written to; do not try to read a file that does not exist yet.
        preload: false

        path: panel.configDirectory + "/export.json"

        atomicWrites: true

        // Reported only once the file is really written (or not).
        onSaved: configBackend.report("Exported to " + exportFile.path + ".", false)
        onSaveFailed: error =>
            configBackend.report("Could not write " + exportFile.path + ": " + FileViewError.toString(error) + ".", true)
    }

    Command {
        id: importReader

        command: ["cat", panel.configDirectory + "/import.json"]

        stdout: StdioCollector {
            id: importOutput

            onStreamFinished: configBackend.importText(importOutput.text)
        }

        onExited: (exitCode, exitStatus) => {
            if (exitCode !== 0)
                configBackend.report("No import.json found in " + panel.configDirectory + ".", true)
        }
    }

    // Central configuration
    IslandSettings {
        id: appSettings
        preferences: userPreferences
        colorManager: paletteManager
        iconStyles: iconStyleBackend
        appIcons: appIconThemeBackend
        settled: false
        hyprlandOurs: hyprlandConfigBackend.ours
        hyprlandBlurs: Glass.blurs(inputOptionsBackend.effective, inputOptionsBackend.modeOverrides)
        onBattery: powerBackend.runningOnBattery
    }

    // App icons from an installed icon theme ("" = the system's).
    AppIconThemeManager {
        id: appIconThemeBackend

        theme: userPreferences.appIconTheme
    }

    // Icon styles (R61): which drawing each UI icon uses.
    IconStyleManager {
        id: iconStyleBackend

        styleId: userPreferences.iconStyle
        overridesText: userPreferences.iconOverridesJson

        onOverridesChangeRequested: text => userPreferences.iconOverridesJson = text
    }

    ColorManager {
        id: paletteManager

        themeId: appSettings.paletteKey

        appearanceMode: appSettings.appearanceMode
    }

    // Pictures of the screens taken just before the lock (no black flash);
    // in this window because a picture needs a visible window. 0x0, clipped:
    // never seen.
    LockBackdropCapture {
        id: lockBackdropCapture
    }

    // Main Island
    Island {
        id: island

        settings: appSettings
        pillMenuOpen: windowMenu.open
        screenHeight: panel.screen ? panel.screen.height : 0
        systemInfoManager: systemInfoBackend
        idleTransient: idleTransientBackend
        alarmManager: alarmBackend
        updateAttention: updateBackend.attention
        commandManager: commandBackend
        applicationManager: applicationBackend
        activePopup: panel.activePopup
        powerManager: powerBackend
        inputManager: inputService
        weatherManager: weatherBackend
        timeDateManager: timeDateBackend
        reminderManager: reminderBackend
        controlCentreService: controlCentreManager


        notificationManager: notificationBackend

        // Privacy dots on the island.
        microphoneInUse: privacyBackend.microphoneInUse
        screenRecording: quickToggleBackend.recordingActive

        // Workspaces in the pill module; the badge after a switch.
        workspaceItems: workspaceBackend.items
        workspacesShown: workspaceBackend.shown
        workspaceBadge: workspaceBackend.badge
        onWorkspaceRequested: workspaceId => workspaceBackend.activate(workspaceId)

        // The window pill.
        windowManager: windowBackend
        windowModes: windowModes
        onWindowRestoreRequested: address => windowBackend.run(address, "restore")
        onWindowMenuRequested: (kind, address, x, y) => {
            const at = island.mapToItem(null, x, y)
            const screen = panel.screen || Quickshell.screens[0]
            windowMenu.openAt(kind, address, at.x + screen.x, at.y + screen.y)
        }

        anchors.horizontalCenter: parent.horizontalCenter

        y: appSettings.islandTop

        // Handle module requests.
        onModuleRequested: (requestedId) => {

            // System Information module button
            // and Idle logo both open Dashboard.
            const targetId = requestedId === "system-info" ? "dashboard" : requestedId

            if (targetId === "settings") {

                // An open popup would keep the pointer from the window.
                panel.closePopup()
                panel.openSettings()

                return
            }    

            if (IpcRoutes.isPopup(targetId))
                panel.togglePopup(targetId)
            else
                console.warn("[Shell] Unknown module requested:", requestedId)
        }
    }

    // SPOTLIGHT INPUT HANDLER
    onActivePopupChanged: {
        if (activePopup !== "spotlight")
            return

        Qt.callLater(() => {

            if (panel.activePopup === "spotlight") {
                island.requestSpotlightFocus()
            }
        })
    }

    // =================================
    // IDLE WORK AREA RESERVATION
    // =================================

    PanelWindow {

        screen: panel.screen

        anchors {
            top: true
            left: true
            right: true
        }

        // Permanent workspace reservation.
        // Never changes when a popup opens or closes.

        visible: true

        implicitHeight: appSettings.idleReservedTopHeight

        exclusiveZone: appSettings.idleReservedTopHeight

        exclusionMode: ExclusionMode.Normal

        color: "transparent"

        surfaceFormat.opaque: false

        WlrLayershell.layer: WlrLayer.Top

        WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

        // Completely click-through.
        mask: Region {
            item: null
        }
    }

    // =================================
    // WINDOW INPUT MASK: FOLLOWING THE ISLAND
    // =================================

    // Quickshell hears of a region's own item (another one, moved, resized) but
    // not of what that item sits in. So when the Island moves, or the parts in
    // it have changed places, the mask is worked out again, all of it: a list of
    // regions here had forgotten the window pill (R75).
    function refreshInputMask() {
        inputMask.changed()
    }

    Connections {
        target: island

        function onXChanged() { panel.refreshInputMask() }
        function onYChanged() { panel.refreshInputMask() }
        function onModuleOpenChanged() { Qt.callLater(panel.refreshInputMask) }
        function onSystemTrayReadyChanged() { Qt.callLater(panel.refreshInputMask) }
        function onSurfaceMorphFinished() { Qt.callLater(panel.refreshInputMask) }
        function onBannerShownChanged() { Qt.callLater(panel.refreshInputMask) }
    }

    PowerManager {
        id: powerBackend
    }

    // Settings > Power: automatic power saver, battery notices and idle
    // actions. Event-driven; an idle monitor exists only while chosen.
    PowerAutomation {
        id: powerAutomation

        powerManager: powerBackend
        systemActions: systemActionsBackend
        lockScreen: lockScreenManager

        saverOnBattery: userPreferences.powerSaverOnBattery
        saverBelow: userPreferences.powerSaverBelow
        saverPrevious: userPreferences.powerSaverPrevious
        onSaverPreviousEdited: mode => userPreferences.powerSaverPrevious = mode
        ready: panel.preferencesReady
        lowNotice: userPreferences.batteryLowNotice
        lowLevel: userPreferences.batteryLowLevel
        fullNotice: userPreferences.batteryFullNotice
        lockMinutes: userPreferences.idleLockMinutes
        screensMinutes: userPreferences.idleScreensOffMinutes
        sleepMinutes: userPreferences.idleSleepMinutes
        sleepOnBatteryOnly: userPreferences.idleSleepOnBatteryOnly
        keepAwake: quickToggleBackend.caffeineEnabled
        monitoring: panel.settingsWindowOpen && settingsWindow.powerWanted
    }

    InputManager {
        id: inputService

        settings: appSettings
        configDirectory: panel.configDirectory
        clipboardRecordingEnabled: userPreferences.clipboardRecordingEnabled
        layoutPerWindow: userPreferences.keyboardLayoutPerWindow
    }

    // The Keyboard page's system side (locale, fcitx5, keyboard picture);
    // it runs nothing until the page asks.
    LanguageManager {
        id: languageBackend
    }

    SystemInfoManager {
        id: systemInfoBackend
    }

    CapabilityManager {
        id: capabilityBackend
    }

    WeatherManager {
        id: weatherBackend

        settings: appSettings
    }

    CommandManager {
        id: commandBackend
    }

    ApplicationManager {
        id: applicationBackend
    }

    ConnectivityManager {
        id: connectivityBackend

        settings: appSettings
    }

    // IP address, DNS, VPN, hidden networks and the hotspot (nmcli). It reads
    // nothing until the Settings window is open.
    NetworkDetailsManager {
        id: networkDetailsBackend

        ready: panel.settingsWindowOpen
    }

    MediaManager {
        id: mediaBackend

        monitoring: panel.activePopup === "control-centre"
    }

    // =================================
    // WINDOWS (R71)
    // =================================

    // The open windows and what can be done with one of them.
    WindowManager {
        id: windowBackend

        wanted: settingsPlace.shown || panel.settingsWindowOpen || appSettings.windowPillEnabled || windowMenu.open
        minimises: titleBarBackend.bars || (appSettings.windowPillEnabled && appSettings.windowPillMinimised)
        stripScreen: (panel.screen || Quickshell.screens[0] || { name: "" }).name
        stripHeight: appSettings.idleReservedTopHeight

        // The green button of a title bar.
        onMenuRequested: (address, x, y) => windowMenu.openAt("window", address, x, y)
    }

    WindowMenuLayer {
        id: windowMenu

        settings: appSettings
        manager: windowBackend
        optionsManager: inputOptionsBackend
        modeManager: windowModes

        onSettingsRequested: (page, tab) => {
            settingsWindow.openPage(page, tab)
            panel.openSettings()
        }
    }

    // "Keep this?" after DynoShell became the Hyprland config.
    HyprlandQuestionLayer {
        settings: appSettings
        manager: hyprlandConfigBackend
        bindings: keybindingsBackend.bindings
    }

    // =================================
    // SETTINGS WINDOW
    // =================================

    // An ordinary window: it can float, follow the layout, be maximised or
    // fullscreen, and opens again as it was closed.
    AppWindowPlace {
        id: settingsPlace

        manager: windowBackend
        title: settingsFrame.title
        open: panel.settingsWindowOpen
        stored: userPreferences.settingsWindowJson
        screen: panel.screen

        onStoreRequested: text => userPreferences.settingsWindowJson = text
    }

    FloatingWindow {
        id: settingsFrame

        title: "DynoShell Settings"
        visible: settingsPlace.shown

        implicitWidth: settingsPlace.normal.width
        implicitHeight: settingsPlace.normal.height
        minimumSize: settingsPlace.smallest

        color: appSettings.popupColors.common.surfaceContainer

        // Closed by Hyprland (a shortcut, a rule, its title bar).
        onClosed: panel.settingsWindowOpen = false
        onWidthChanged: settingsPlace.look()
        onHeightChanged: settingsPlace.look()

        // Escape closes the Settings window.
        Shortcut {
            sequence: "Escape"
            enabled: panel.settingsWindowOpen

            onActivated: panel.settingsWindowOpen = false
        }

        HoverHandler {
            onHoveredChanged: settingsPlace.look()
        }

        SettingsWindow {
            id: settingsWindow

            anchors.fill: parent

            open: panel.settingsWindowOpen

            settings: appSettings
            preferences: userPreferences
            capabilities: capabilityBackend
            configManager: configBackend
            keybindingsManager: keybindingsBackend
            lockScreenManager: lockScreenManager
            inputManager: inputService
            inputOptionsManager: inputOptionsBackend
            titleBarManager: titleBarBackend
            languageManager: languageBackend
            notificationManager: notificationBackend
            powerManager: powerBackend
            connectivityManager: connectivityBackend
            networkDetailsManager: networkDetailsBackend
            systemInfo: systemInfoBackend
            levelsService: levelsBackend
            audioService: audioDevicesBackend
            displayManager: displayBackend
            nightLight: nightLightBackend
            wallpaperManager: wallpaperBackend
            timeDateManager: timeDateBackend
            powerAutomation: powerAutomation
            updateManager: updateBackend
            hyprlandConfig: hyprlandConfigBackend
            soundManager: soundBackend
            alarmManager: alarmBackend
            weatherManager: weatherBackend
            configDirectory: panel.configDirectory
            appVersion: versionFile.loaded ? versionFile.text().trim() : ""

            windowActive: settingsWindow.Window.active
            titleBar: TitleBars.values(userPreferences.titleBarsJson)

            onImportRequested: importReader.running = true

            onCloseRequested: panel.settingsWindowOpen = false
            onMinimiseRequested: windowBackend.run(settingsPlace.address, "minimise")
            onMaximiseRequested: windowBackend.run(settingsPlace.address, "maximise")
            onMoveRequested: settingsFrame.startSystemMove()
            onMenuRequested: (x, y) => {
                if (settingsPlace.client)
                    windowMenu.openAt("window", settingsPlace.address, settingsPlace.client.x + x, settingsPlace.client.y + y)
            }
        }
    }

    // =================================
    // SYSTEM ACTIONS SERVICE
    // =================================

    SystemActionsManager {
        id: systemActionsBackend

        settings: appSettings
        lockScreen: lockScreenManager
        capabilities: capabilityBackend
        lockBeforeSuspend: userPreferences.lockBeforeSleep
    }

    // =================================
    // LOCK SCREEN
    // =================================

    LockScreenManager {
        id: lockScreenManager

        enabled: userPreferences.lockScreenEnabled
        systemActions: systemActionsBackend
        motionEnabled: appSettings.motion.global.motionEnabled
        backdropCapture: lockBackdropCapture

        // Open, closing or still changing size: the lock waits for it to close.
        islandBusy: island.anyPopupOpen
            || island.anyPopupClosing
            || island.moduleOpen
            || island.bannerShown
            || island.trayMenuOpen
            || Math.abs(island.surfaceInputRegion.width - island.targetSurfaceWidth) > 1
            || Math.abs(island.surfaceInputRegion.height - island.targetSurfaceHeight) > 1

        onPrepareToLock: panel.closeAll()

        surfaceComponent: Component {
            LockSurface {
                settings: appSettings
                manager: lockScreenManager
                mediaManager: mediaBackend
                powerManager: powerBackend
                connectivityManager: connectivityBackend
                updateManager: updateBackend
            }
        }

        // Close what is open and remember where the Island is, so the lock
        // pill starts on top of it and grows back into its resting shape.
        onAboutToLock: {
            lockScreenManager.islandStart = island.currentBox()

            panel.closeAll()

            lockScreenManager.islandGeometry = island.restingBox()
            lockScreenManager.islandCoverArea = island.coveredArea()

            lockScreenManager.islandScreenName =
                panel.screen ? panel.screen.name
                : (Quickshell.screens.length > 0 ? Quickshell.screens[0].name : "")
        }
    }


    // =================================
    // NOTIFICATION SERVICE
    // =================================

    NotificationManager {
        id: notificationBackend

        mutedAppsText: userPreferences.notificationMutedApps

        suppressDaemonBanners: userPreferences.notificationSuppressDaemonBanners

        dndActive: controlCentreManager.quickToggleDndEnabled

        configHome: Quickshell.env("XDG_CONFIG_HOME") || (Quickshell.env("HOME") + "/.config")

        onMutedAppsEdited: text =>
            userPreferences.notificationMutedApps = text
    }

    // =================================
    // RINGTONES (R63)
    // =================================

    // Sounds for events, alarms and timers. Nothing runs between sounds;
    // udev is watched for USB plugs only while those sounds are on.
    SoundManager {
        id: soundBackend

        preferences: userPreferences
        capabilities: capabilityBackend
        dnd: controlCentreManager.quickToggleDndEnabled
        fullscreen: fullscreenWatcher.fullscreen
    }

    // Alarms, the timer and the stopwatch: one timer to the next alarm only.
    AlarmManager {
        id: alarmBackend

        preferences: userPreferences
        sounds: soundBackend
    }

    // Which event makes which sound.
    SoundEvents {
        sounds: soundBackend

        notifications: notificationBackend
        reminders: reminderBackend
        power: powerBackend
        automation: powerAutomation
        toggles: quickToggleBackend
        lockScreen: lockScreenManager
        levels: levelsBackend
        updates: updateBackend

        popupOpen: island.anyPopupOpen
        tapsWanted: userPreferences.soundUiClicks
    }

    Connections {
        target: notificationBackend
        function onDaemonStarted() { quickToggleBackend.daemonStarted() }
    }

    // Unlocking is the usual way back from sleep: catch up on alarms.
    Connections {
        target: lockScreenManager
        function onPhaseChanged() {
            if (lockScreenManager.phase === "unlocked")
                alarmBackend.wake()
        }
    }

    // =================================
    // QUICK TOGGLE SERVICE
    // =================================

    QuickToggleManager {
        id: quickToggleBackend

        settings: appSettings
        usesMako: notificationBackend.usesMako
    }

    // =================================
    // SOUND DEVICES (SETTINGS)
    // =================================

    // Output and input devices, microphone and app volumes for Settings >
    // Sound & Display; runs only while that page is open.
    AudioDevicesManager {
        id: audioDevicesBackend

        monitoring: panel.settingsWindowOpen && settingsWindow.soundWanted
    }

    // =================================
    // MICROPHONE-IN-USE DOT
    // =================================

    PrivacyManager {
        id: privacyBackend

        soundServerUp: levelsBackend.volumeAvailable
    }

    // =================================
    // HYPRLAND WORKSPACES
    // =================================

    WorkspaceManager {
        id: workspaceBackend
    }

    // =================================
    // VOLUME AND BRIGHTNESS SERVICE
    // =================================

    SystemLevelsManager {
        id: levelsBackend

        // Also watched while the HUD is on, and while the Sound & Display page of
        // Settings is open: volume by pactl events, brightness by a slow timer.
        monitoring:
            panel.activePopup === "control-centre"
            || userPreferences.idleHudEnabled
            || (panel.settingsWindowOpen && settingsWindow.levelsWanted)
        shown: panel.activePopup === "control-centre" || (panel.settingsWindowOpen && settingsWindow.levelsWanted)
        screens: Quickshell.screens.map(screen => screen.name).filter(name => name !== "")
    }

    // =================================
    // IDLE LEVEL HUD AND MINI MEDIA
    // =================================

    IdleTransientManager {
        id: idleTransientBackend

        settings: appSettings
        source: controlCentreManager

        idleActive: !island.moduleOpen
    }

    // =================================
    // ARTWORK ACCENT
    // =================================

    // One colour from the cover that is playing, readable on the island
    // surface. IslandSettings glides to it (RGB) for the pill module and the
    // dashboard.
    MediaAccentExtractor {
        id: mediaAccentExtractor

        source: idleTransientBackend.mediaArtUrl
        active: userPreferences.mediaAccentEnabled && idleTransientBackend.mediaActive
        surfaceColor: appSettings.idleColors.surfaceColor
    }

    Binding {
        target: appSettings
        property: "mediaAccentSource"
        value: mediaAccentExtractor.accent
    }

    // =================================
    // CONTROL CENTRE MANAGER
    // =================================

    ControlCentreManager {
        id: controlCentreManager

        connectivityService: connectivityBackend
        mediaService: mediaBackend
        systemActionsService: systemActionsBackend
        quickToggleService: quickToggleBackend
        levelsService: levelsBackend
        capabilityService: capabilityBackend

        onSettingsRequested: page => {
            panel.activePopup = ""
            if (page !== "")
                settingsWindow.openPage(page, "")
            panel.openSettings()
        }
    }
}

