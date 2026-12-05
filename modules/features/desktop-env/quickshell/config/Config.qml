pragma Singleton
pragma ComponentBehavior: Bound
import Quickshell
import QtQuick

// Settings for the shell. Every value here is a literal you can edit.
//
// Layout that depends on the session (compositor, $HOME, environment
// overrides) lives in services/Session.qml, and transient state that resets on
// restart lives in services/UiState.qml. Sections follow the order: theme
// tokens, bar, command centre, launcher, media, notifications, lock screen,
// audio and OSD, tray, external commands.
Singleton {
    // Fonts and type scale. Nix generates the real values into Colours.qml;
    // these are the fallbacks Session uses when a generated value is missing.
    readonly property string monoFont: "JetBrainsMono Nerd Font"
    readonly property string sansFont: "SF Pro Text"
    readonly property string serifFont: "Instrument Serif"

    // Body sizes stay compact; the display steps follow the golden ratio
    // (13 -> 21 -> 34 -> 55 -> 89) for headings, clocks and hero values.
    readonly property int fontSizeXs: 11
    readonly property int fontSizeSm: 12
    readonly property int fontSizeMd: 13
    readonly property int fontSizeLg: 15
    readonly property int fontSizeXl: 21
    readonly property int fontSize2xl: 34
    readonly property int fontSize3xl: 55
    readonly property int fontSize4xl: 89
    readonly property int iconSizeSm: 13
    readonly property int iconSizeMd: 16
    readonly property int iconSizeLg: 18
    readonly property int iconSizeXl: 24
    // Letter spacing on the serif display clocks.
    readonly property int displayLetterSpacing: 2

    // Spacing scale. From spaceXs up each step multiplies by 1.618 and rounds
    // to even pixels; space2xs is the half step for micro gaps. Use space2xs for
    // related text lines, spaceXs for micro insets, spaceSm for icon-label gaps
    // and compact chips, spaceMd for rows and list padding, spaceLg for card
    // padding and section gaps, and spaceXl upward for hero spacing and screen
    // edges.
    readonly property int space2xs: 2
    readonly property int spaceXs: 4
    readonly property int spaceSm: 6
    readonly property int spaceMd: 10
    readonly property int spaceLg: 16
    readonly property int spaceXl: 26
    readonly property int space2xl: 42
    readonly property int space3xl: 68

    // Border widths and corner radii. Radii reuse the spacing steps so nested
    // surfaces and controls keep the same proportions.
    readonly property int borderWidth: 1
    readonly property int borderWidthFocus: 2
    readonly property int itemRadiusXs: 6
    readonly property int itemRadiusSm: 10
    readonly property int itemRadiusMd: 16
    // Overlay scrollbar shared by every list. The thumb is a full pill, so its
    // radius follows the width.
    readonly property int scrollBarWidth: 10

    // Shared pill, surface and animation tokens. Every clickable pill, chip
    // and icon button uses the same hover growth and press squash.
    readonly property int pillHeightHorizontal: 26
    readonly property int pillHeightVertical: 30
    readonly property int pillPaddingHorizontal: 12
    readonly property int buttonSizeSm: spaceXl + space2xs
    readonly property int buttonSizeMd: spaceXl + spaceSm
    readonly property int buttonSizeLg: space2xl + spaceSm
    readonly property real hoverScale: 1.04
    readonly property real pressScale: 0.94
    readonly property int animFastMs: 100
    readonly property int animNormalMs: 120
    readonly property int animSmoothMs: 150
    // Full-screen panels share one entrance and exit pace. The slide is the
    // small vertical rise a centred dialog makes as it fades in.
    readonly property int overlayOpenMs: 250
    readonly property int overlayCloseMs: 180
    readonly property int overlaySlideOffset: spaceLg

    // Status bars
    readonly property int barHeight: 35
    readonly property int barWidth: 42
    // Default edge for the Niri side bar; $QS_BAR_SIDE overrides it.
    readonly property string barSide: "left"
    readonly property int barHorizontalMargin: spaceLg
    readonly property int barLeftSpacing: spaceMd
    readonly property int barRightSpacing: spaceMd
    readonly property int barMarginTop: spaceMd
    readonly property int barMarginBottom: spaceMd
    readonly property int barMarginLeft: spaceXs
    readonly property int barMarginRight: spaceXs
    readonly property int barSpacing: spaceMd
    readonly property int minWorkspaces: 5

    // Which widgets the bar shows. Order is fixed in bar/bar.qml; the shared
    // widgets keep working normally in the Command Centre and lock screen.
    readonly property bool barShowClock: true
    readonly property bool barShowCommandCentre: true
    readonly property bool barShowLayout: true
    readonly property bool barShowWindowTitle: true
    readonly property bool barShowWorkspaces: true
    readonly property bool barShowTray: true
    readonly property bool barShowMedia: true
    readonly property bool barShowVolume: true
    readonly property bool barShowNetwork: true
    readonly property bool barShowBattery: true
    readonly property bool barShowLogitech: true

    // Bar widgets that carry their own geometry
    readonly property int volBarHeight: 64
    readonly property int wifiMaxTextLength: 90
    readonly property int windowTitleMaxWidthHorizontal: 350
    readonly property int windowTitleMaxWidthVertical: 120
    // Long titles wrap in the hover tooltip instead of running off screen.
    readonly property int windowTitleTooltipMaxWidth: 420
    readonly property int workspaceDotSize: 12
    readonly property int workspaceDotSizeFocused: 34
    readonly property int workspaceDotSpacing: spaceSm

    // Command centre
    // Layout: "sidebar" for the edge panel, "bento" for the centred
    // full-screen widget board.
    readonly property string commandCentreLayout: "bento"
    readonly property int commandCentreWidth: 500
    readonly property int commandCentreRadius: spaceXl
    readonly property int commandCentreMargin: spaceLg
    readonly property int commandCentreSlideOffset: 60
    // Bento panel size as a fraction of the screen, so the board keeps the same
    // proportions on every display. The screen margins clamp it inwards, so a
    // ratio near 1.0 still leaves a gap at the edges.
    readonly property real commandCentreBentoWidthRatio: 0.7
    readonly property real commandCentreBentoHeightRatio: 0.75
    // Widths of the notification column and the weather/calendar column, as a
    // fraction of the board width. The main column takes what is left.
    readonly property real commandCentreBentoNotificationRatio: 0.325
    readonly property real commandCentreBentoSideRatio: 0.27
    // Opacity of the backdrop behind the bento panel.
    readonly property real commandCentreBentoScrim: 0.55
    // Draw one raised surface behind the bento board so the cards read as a
    // single panel. Off, the cards float over the dimmed desktop.
    readonly property bool commandCentreBentoSurface: false
    // Interior padding of the command centre cards and the gap between the
    // blocks inside them. Every card uses these so the board keeps one rhythm.
    readonly property int commandCentreCardPadding: spaceXl
    readonly property int commandCentreCardSpacing: spaceXl
    // How often the bento system card samples CPU and memory, in milliseconds.
    readonly property int systemStatsInterval: 3000
    // Weather is fetched on demand when the command centre opens, then cached
    // for this many minutes. There is no background polling.
    readonly property int weatherCacheMinutes: 10
    // Place name or coordinates for the weather card. Empty lets wttr.in pick
    // the location from the request address.
    readonly property string weatherLocation: "Tauranga"
    // Show the three-day forecast strip in the weather card.
    readonly property bool weatherShowForecast: true
    readonly property string commandCentreClockFormat: "HH:mm"
    readonly property string commandCentreDateFormat: "dddd, MMMM d"
    // Default edge; $QS_COMMAND_CENTRE_SIDE overrides it.
    readonly property string commandCentreSide: "left"
    readonly property bool ccShowSinkSwitcher: true
    // Place the output chips above the volume slider instead of below it.
    readonly property bool ccSinkSwitcherAboveVolume: false
    // Microphone slider visibility: "smart" (only while a capture stream is
    // active), "always", or "hidden".
    readonly property string ccMicSliderMode: "smart"
    readonly property bool ccShowBrightnessSlider: true
    // Mixer shortcut at the start of the output row. Empty label renders the
    // gear on its own.
    readonly property bool ccShowAudioMixer: true
    readonly property string ccAudioMixerLabel: ""

    // Launcher
    readonly property int launcherWidth: 760
    readonly property int launcherHeight: 500
    readonly property int launcherMaxResults: 50
    readonly property int launcherRecentCount: 20

    // Media
    // Whether the command centre's media card always stays visible, showing
    // "Nothing is playing" when no media is active.
    readonly property bool alwaysShowMediaCard: true
    readonly property bool mediaShowPlayerBadge: true
    readonly property bool mediaAllowPlayerSwitch: true
    readonly property int mediaPopupWidth: 360
    // Longest track label the bar media pill shows before eliding.
    readonly property int mediaBarTextMaxWidth: 200
    readonly property bool animateMediaIcon: false
    readonly property int mediaRotationDuration: 4000
    readonly property int mediaSeekDebounceMs: 200

    // Clock
    readonly property string timeFormat: "HH:mm"
    // Month grid in the bar clock popup; the bento calendar sizes its own cells.
    // The cell runs a little above the spacing scale so the 15px numbers keep
    // a comfortable margin.
    readonly property int calendarCellSize: 34
    readonly property int calendarCellSpacing: spaceXs
    readonly property int calendarContentPadding: spaceMd + space2xs

    // Popup and tooltip layer
    readonly property int popupGap: 42
    // Width cap for a tooltip card; longer text wraps instead of widening it.
    readonly property int popupMaxWidth: 280
    // Base width the tooltip layer reserves. It covers the popups the bar
    // declares, so opening or swapping one never resizes the layer surface.
    readonly property int popupLayerWidth: Math.max(
      popupMaxWidth,
      windowTitleTooltipMaxWidth,
      mediaPopupWidth,
      trayMenuWidth)
    readonly property int popupRadius: itemRadiusMd
    readonly property int popupContentMargins: spaceLg
    readonly property int popupContentSpacing: spaceSm
    readonly property int popupShowDelay: 150
    readonly property int popupFadeMs: 120
    // Entrance offset: the card slides this far out from the bar as it fades in.
    readonly property int popupSlideOffset: 6
    // Longest a card waits for custom content to report ready before it fades
    // in anyway, so content that never reports cannot stay hidden.
    readonly property int popupSettleMs: 250
    // Generous window so the cursor can cross the gap without flicker.
    readonly property int popupGraceMs: 700

    // Notifications
    // Position on screen: "top-left", "top-centre" (or "top"), "top-right",
    // "centre-left", "centre", "centre-right", "bottom-left",
    // "bottom-centre" (or "bottom"), "bottom-right".
    readonly property string notifPosition: "top-right"
    readonly property int notifMarginX: spaceLg
    readonly property int notifMarginY: spaceLg
    readonly property int notifTimeoutMs: 5000
    readonly property int notifTimeoutLowMs: 3000
    // 0 = persistent, do not auto-dismiss.
    readonly property int notifTimeoutCriticalMs: 0
    readonly property int notifMaxVisible: 5
    readonly property int notifMaxHistory: 30
    readonly property int notifWidth: 320
    readonly property int notifRadius: itemRadiusMd
    readonly property int notifCardMargins: spaceLg
    readonly property int notifSpacing: spaceMd
    // Entry and reorder animation for toasts.
    readonly property int notifAnimMs: 250
    // Scale applied to a card on hover.
    readonly property real notifHoverScale: 1.01
    readonly property int notifIconSize: 40
    readonly property int notifMediaIconSize: 48
    readonly property int notifIconRadius: itemRadiusMd
    readonly property int notifMaxLines: 5
    readonly property bool notifShowActions: true
    readonly property bool notifDismissOnAction: true
    readonly property bool notifShowMediaToasts: true
    // Keep MPRIS track changes in the notification history. Off by default
    // because the media card already shows now playing.
    readonly property bool notifMediaHistory: false
    readonly property bool notifAllScreens: false
    // "dismiss" or "focus".
    readonly property string notifLeftClickAction: "dismiss"
    readonly property string notifDefaultFallbackLogo: "preferences-desktop-notification"
    readonly property string notifDefaultFallbackGlyph: "󰂚"

    // App name or desktop entry to preferred system icon override. Apps whose
    // icon name matches their appName or .desktop entry are resolved
    // automatically by NotificationIcons via Quickshell.iconPath / DesktopEntries.
    readonly property var notifAppIcons: ({
            "discord": "vesktop",
            "webcord": "vesktop",
            "spotify": "spotify-client",
            "firefox": "firefox-devedition",
            "helium": "helium",
            "vscode": "code",
            "neovim": "nvim",
            "telegram": "telegram",
            "signal": "signal-desktop",
            "amberol": "io.bassi.Amberol",
            "boxbuddy": "io.github.dvlv.boxbuddyrs",
            "pavucontrol": "org.pulseaudio.pavucontrol",
            "nix": "nix-snowflake"
        })

    // Fallback Nerd Font glyphs when no icon or image is available.
    readonly property var notifAppGlyphs: ({
            "discord": "󰙯",
            "vesktop": "󰙯",
            "webcord": "󰙯",
            "spotify": "󰓇",
            "music": "󰎈",
            "amberol": "󰎈",
            "firefox": "󰈹",
            "chrome": "󰊯",
            "chromium": "󰊯",
            "brave": "󰊯",
            "browser": "󰈹",
            "terminal": "󰅍",
            "kitty": "󰅍",
            "foot": "󰅍",
            "alacritty": "󰅍",
            "code": "󰨞",
            "vscode": "󰨞",
            "vscodium": "󰨞",
            "editor": "󰨞",
            "nvim": "󰨞",
            "neovim": "󰨞",
            "steam": "󰓓",
            "telegram": "󰔁",
            "slack": "󰒱",
            "signal": "󰍡",
            "mail": "󰇮",
            "thunderbird": "󰇮",
            "volume": "󰕾",
            "audio": "󰕾",
            "pipewire": "󰕾",
            "wireplumber": "󰕾",
            "network": "󰤨",
            "wifi": "󰤨",
            "bluetooth": "󰂯",
            "battery": "󰂄",
            "power": "󰂄",
            "upower": "󰂄",
            "brightness": "󰃠",
            "backlight": "󰃠",
            "screenshot": "󰄄",
            "grim": "󰄄",
            "package": "󰏗",
            "nix": "󰏗",
            "system": "󰍹"
        })

    // Known browser and media player apps for media detection.
    readonly property var notifMediaApps: ["spotify", "amberol", "zen", "helium", "qutebrowser", "firefox", "chrome", "chromium", "brave", "vivaldi", "librewolf", "vlc", "mpv"]

    // Lock screen
    // Empty means the bundled avatar; empty wallpaper means
    // $HOME/Pictures/wallpaper. Both are resolved in Session.qml.
    readonly property string lockAvatarPath: ""
    readonly property string lockWallpaperPath: ""
    readonly property string lockFallbackIcon: "󰀉"
    readonly property string lockClockFormat: "HH:mm"
    readonly property string lockDateFormat: "dddd, MMMM d"
    readonly property int lockCardWidth: 440
    readonly property int lockAvatarSize: 64
    readonly property int lockInputRadius: itemRadiusMd
    readonly property real lockBackgroundDimming: 0.8
    readonly property real lockBlurPercentage: 0.5
    // The lock surface keeps an opaque background, so this only fades the
    // wallpaper and content in without exposing the desktop.
    readonly property int lockContentFadeMs: 200
    // Status pill cluster: "top-right" (default), "top-left", "bottom-right",
    // "bottom-left", or "split" / "corners". $QS_LOCK_STATUS_POS overrides it.
    readonly property string lockStatusPosition: "top-right"
    readonly property int lockStatusMargin: spaceXl
    readonly property int lockStatusSpacing: spaceMd

    // Audio, microphone, brightness and OSD
    readonly property real volStep: 0.05
    readonly property real volMax: 1.5
    readonly property real micStep: 0.05
    readonly property real brightnessStep: 0.05
    readonly property bool osdEnabled: true
    // Position on screen: "bottom" (or "bottom-centre"), "top" (or
    // "top-centre"), "centre", "top-left", "top-right", "bottom-left",
    // "bottom-right".
    readonly property string osdPosition: "bottom-centre"
    readonly property bool osdAllScreens: false
    readonly property int osdTimeoutMs: 1800
    readonly property int osdWidth: 260
    readonly property int osdHeight: 48
    // -1 = full pill capsule (osdHeight / 2).
    readonly property int osdRadius: -1
    // Distance the pill travels as it fades in.
    readonly property int osdSlideOffset: spaceMd
    readonly property int osdMarginX: spaceXl
    readonly property int osdMarginY: space3xl

    // Network and Bluetooth status menus
    readonly property int statusMenuWidth: 460
    readonly property int statusMenuHeight: 520

    // System tray
    // Case-insensitive list of tray app IDs, titles, or substrings to hide by
    // default (e.g. ["nm-applet", "blueman", "steam"]).
    readonly property var trayHiddenApps: ["nm-applet", "vicinae"]
    // Left-click behaviour on tray icons:
    //   "focus"    = raise the window, activating the app only when it has none
    //   "activate" = native StatusNotifierItem activate() only
    //   "menu"     = open the context menu on left-click too
    readonly property string trayLeftClickAction: "focus"
    readonly property int trayIconSize: 15
    readonly property int trayButtonSize: 20
    readonly property int traySpacing: spaceXs
    readonly property int traySidePillWidth: 34
    readonly property int trayMenuWidth: 240
    // Show the SNI ID under the app name, which helps when building trayHiddenApps.
    readonly property bool trayShowAppIdInMenu: false
    readonly property bool trayAllowSessionHide: true

    // Screenshots
    // The overlay dims the frozen frame by this much outside the selection.
    readonly property real screenshotDimOpacity: 0.55

    // External apps and system commands
    readonly property var cmdMixer: ["pavucontrol"]
    readonly property var cmdNetworkManager: ["kitty", "--single-instance", "-e", "nmtui"]
    readonly property var cmdBluetoothManager: ["blueman-manager"]
    readonly property var cmdOpenLogi: ["openlogi-desktop"]
    // Background battery poll, in milliseconds. Hovering the bar widget tops
    // the reading up, so this only needs to catch drains nobody is looking at.
    readonly property int logitechPollMs: 300000
    readonly property var cmdScreenshot: ["quickshell", "ipc", "call", "screenshot", "region"]
    readonly property var cmdLock: ["quickshell", "ipc", "call", "lockscreen", "lock"]
    readonly property var cmdSleep: ["systemctl", "suspend"]
    readonly property var cmdReboot: ["systemctl", "reboot"]
    readonly property var cmdPoweroff: ["systemctl", "poweroff"]
    // Prefixes used by the launcher, so the terminal can be swapped.
    readonly property var cmdTerminal: ["kitty", "-e"]
    readonly property var cmdClipboard: ["wl-copy"]
}
