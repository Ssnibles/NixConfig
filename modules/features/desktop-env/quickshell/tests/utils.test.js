// Unit tests for the pure helpers in config/Utils.js.
//
// Utils.js is a QML `.pragma library` file, so it can't be `require`d directly.
// We strip the pragma, run it in an isolated VM context, and provide a minimal
// Qt stub. Only pure functions (no Quickshell/Config access) are exercised.
//
// Run with:  node --test modules/features/desktop-env/quickshell/tests/

const { test } = require('node:test')
const assert = require('node:assert/strict')
const fs = require('node:fs')
const path = require('node:path')
const vm = require('node:vm')

const utilsPath = path.join(__dirname, '..', 'config', 'Utils.js')
const source = fs
  .readFileSync(utilsPath, 'utf8')
  .replace(/^\s*\.pragma\s+library\s*$/m, '')

const exported = [
  'findFirst',
  'envChoice',
  'overlayMargins',
  'cleanTrackTitle',
  'cleanUrl',
  'pad2',
  'formatTime',
  'prettifyAppName',
  'formatActiveTitle',
  'volumeIcon',
  'micIcon',
  'wifiSignalIcon',
  'batteryIcon',
  'findActivePlayer',
  'resolveMprisPlayer',
  'cyclePlayer',
  'findBatteryDevice',
  'screenAt',
  'screenByName',
  'getOrdinalDate',
  'buildMonthGrid',
  'goToSource',
  'cleanMenuText',
  'isTrayItemHidden',
  'resolveActiveScreen',
  'parseOverlayPosition',
  'resolveOverlayScreens'
]

const sandbox = {
  // Minimal Qt stub: date formatting is exercised indirectly by getOrdinalDate.
  Qt: { formatDate: () => 'X' },
  console
}
vm.createContext(sandbox)
vm.runInContext(source, sandbox)

const U = {}
for (const name of exported) {
  assert.equal(typeof sandbox[name], 'function', `${name} should be defined in Utils.js`)
  U[name] = sandbox[name]
}

test('pad2 always yields two digits', () => {
  assert.equal(U.pad2(0), '00')
  assert.equal(U.pad2(7), '07')
  assert.equal(U.pad2(12), '12')
})

test('formatTime renders m:ss and clamps negatives', () => {
  assert.equal(U.formatTime(0), '0:00')
  assert.equal(U.formatTime(5), '0:05')
  assert.equal(U.formatTime(65), '1:05')
  assert.equal(U.formatTime(3599), '59:59')
  assert.equal(U.formatTime(-10), '0:00')
})

test('cleanTrackTitle strips counters and site suffixes', () => {
  assert.equal(U.cleanTrackTitle('(12) Never Gonna Give You Up - YouTube'), 'Never Gonna Give You Up')
  assert.equal(U.cleanTrackTitle('Song - SoundCloud'), 'Song')
  assert.equal(U.cleanTrackTitle('Song - Spotify'), 'Song')
  assert.equal(U.cleanTrackTitle('  spaced  '), 'spaced')
  assert.equal(U.cleanTrackTitle(''), '')
  assert.equal(U.cleanTrackTitle(null), '')
})

test('cleanUrl unwraps DBus-style quotes', () => {
  assert.equal(U.cleanUrl('"file:///tmp/x.png"'), 'file:///tmp/x.png')
  assert.equal(U.cleanUrl('  https://x/y  '), 'https://x/y')
  assert.equal(U.cleanUrl(''), '')
})

test('prettifyAppName maps known ids and title-cases unknown ids', () => {
  assert.equal(U.prettifyAppName('firefox'), 'Firefox')
  assert.equal(U.prettifyAppName('org.mozilla.firefox'), 'Firefox')
  assert.equal(U.prettifyAppName('vesktop'), 'Vesktop')
  assert.equal(U.prettifyAppName('discord.desktop'), 'Discord')
  assert.equal(U.prettifyAppName('some-random_app'), 'Some Random App')
  assert.equal(U.prettifyAppName(''), '')
})

test('formatActiveTitle normalises common window titles', () => {
  assert.equal(U.formatActiveTitle('file.txt - nvim', 'nvim'), 'Neovim: file.txt')
  assert.equal(U.formatActiveTitle('', 'firefox'), 'Firefox')
  assert.equal(U.formatActiveTitle('Firefox Developer Edition', 'firefox'), 'Firefox')
  // "Program: Title" is preserved as-is.
  assert.equal(U.formatActiveTitle('Terminal: htop', 'kitty'), 'Terminal: htop')
})

test('volumeIcon reflects mute and level', () => {
  assert.equal(U.volumeIcon(0.5, true), '\u{F075F}') // muted
  assert.equal(U.volumeIcon(0, false), '\u{F075F}') // silent
  assert.equal(U.volumeIcon(0.2, false), '\u{F057F}') // low
  assert.equal(U.volumeIcon(0.5, false), '\u{F0580}') // medium
  assert.equal(U.volumeIcon(0.9, false), '\u{F057E}') // high
})

test('batteryIcon handles absent / charging / plugged / level', () => {
  assert.equal(U.batteryIcon(50, false, false, false), '')
  assert.equal(U.batteryIcon(50, true, false, true), '\u{F0084}')
  assert.equal(U.batteryIcon(50, false, true, true), '\u{F06A5}')
  assert.equal(U.batteryIcon(0, false, false, true), '\u{F007A}')
  assert.equal(U.batteryIcon(50, false, false, true), '\u{F007E}')
  assert.equal(U.batteryIcon(75, false, false, true), '\u{F0081}')
  assert.equal(U.batteryIcon(100, false, false, true), '\u{F0079}')
})

test('findFirst returns the first match or null', () => {
  assert.equal(U.findFirst([1, 2, 3], (x) => x > 1), 2)
  assert.equal(U.findFirst([1, 2, 3], (x) => x > 9), null)
  assert.equal(U.findFirst([], () => true), null)
})

test('findActivePlayer prefers playing players with metadata', () => {
  const paused = { isPlaying: false, playbackState: 1, trackTitle: 'Paused' }
  const playingBare = { isPlaying: true, playbackState: 0 }
  const playingMeta = { isPlaying: true, playbackState: 0, trackTitle: 'Live' }
  assert.equal(U.findActivePlayer([paused], 1), paused)
  assert.equal(U.findActivePlayer([playingBare, paused], 1), playingBare)
  assert.equal(U.findActivePlayer([playingBare, playingMeta], 1), playingMeta)
  assert.equal(U.findActivePlayer([], 1), null)
})

test('findBatteryDevice reads the ObjectModel values list', () => {
  const good = { isLaptopBattery: true, ready: true }
  const devices = { values: [{ isLaptopBattery: false, ready: true }, good] }
  assert.equal(U.findBatteryDevice(devices, null), good)
})

test('findBatteryDevice falls back to the display device', () => {
  const display = { ready: true }
  assert.equal(U.findBatteryDevice({ values: [] }, display), display)
  assert.equal(U.findBatteryDevice(null, display), display)
  assert.equal(U.findBatteryDevice(null, null), null)
})

test('screenAt / screenByName resolve against a screen list', () => {
  const screens = [
    { name: 'eDP-1', x: 0, y: 0, width: 1920, height: 1080 },
    { name: 'HDMI-1', x: 1920, y: 0, width: 2560, height: 1440 }
  ]
  assert.equal(U.screenAt(10, 10, screens), screens[0])
  assert.equal(U.screenAt(2000, 100, screens), screens[1])
  assert.equal(U.screenAt(9999, 9999, screens), null)
  assert.equal(U.screenByName('HDMI-1', screens), screens[1])
  assert.equal(U.screenByName('DP-1', screens), null)
})

test('getOrdinalDate picks the correct ordinal suffix', () => {
  assert.equal(U.getOrdinalDate(new Date(2025, 9, 1)), '1st X')
  assert.equal(U.getOrdinalDate(new Date(2025, 9, 2)), '2nd X')
  assert.equal(U.getOrdinalDate(new Date(2025, 9, 3)), '3rd X')
  assert.equal(U.getOrdinalDate(new Date(2025, 9, 4)), '4th X')
  assert.equal(U.getOrdinalDate(new Date(2025, 9, 11)), '11th X')
  assert.equal(U.getOrdinalDate(new Date(2025, 9, 12)), '12th X')
  assert.equal(U.getOrdinalDate(new Date(2025, 9, 13)), '13th X')
  assert.equal(U.getOrdinalDate(new Date(2025, 9, 21)), '21st X')
  assert.equal(U.getOrdinalDate(new Date(2025, 9, 22)), '22nd X')
  assert.equal(U.getOrdinalDate(new Date(2025, 9, 23)), '23rd X')
})

test('goToSource extracts target patterns and invokes raise or actions', () => {
  let raised = false
  const player = {
    raise: () => { raised = true },
    desktopEntry: 'spotify',
    identity: 'Spotify',
    trackTitle: 'Song'
  }
  const targets = U.goToSource(player)
  assert.equal(raised, true)
  assert.ok(targets.includes('spotify'))
  assert.ok(targets.includes('Spotify'))

  let defaultInvoked = false
  const notif = {
    appName: 'vesktop',
    actions: [
      { identifier: 'default', invoke: () => { defaultInvoked = true } }
    ]
  }
  const notifTargets = U.goToSource(notif)
  assert.equal(defaultInvoked, true)
  assert.ok(notifTargets.includes('vesktop'))
  assert.equal(U.goToSource(null).length, 0)
})

test('resolveActiveScreen selects targetScreen, lastActiveScreen, or screen list fallback', () => {
  const s1 = { name: 'eDP-1' }
  const s2 = { name: 'HDMI-1' }
  assert.equal(U.resolveActiveScreen(s1, s2, [s2]), s1)
  assert.equal(U.resolveActiveScreen(null, s2, [s1]), s2)
  assert.equal(U.resolveActiveScreen(null, null, [s1, s2]), s1)
  assert.equal(U.resolveActiveScreen(null, null, []), null)
  assert.equal(U.resolveActiveScreen(null, null, null), null)
})

test('micIcon returns muted glyph when muted or zero and active glyph otherwise', () => {
  assert.equal(U.micIcon(0.8, true), '\u{F036D}')
  assert.equal(U.micIcon(0, false), '\u{F036D}')
  assert.equal(U.micIcon(0.5, false), '\u{F036C}')
})

test('resolveMprisPlayer honours selectedPlayer when present and falls back to findActivePlayer', () => {
  const p1 = { isPlaying: true, playbackState: 0, trackTitle: 'Song 1' }
  const p2 = { isPlaying: false, playbackState: 1, trackTitle: 'Song 2' }
  const pGone = { isPlaying: true, playbackState: 0, trackTitle: 'Closed' }
  assert.equal(U.resolveMprisPlayer([p1, p2], p2, 1), p2)
  assert.equal(U.resolveMprisPlayer([p1, p2], pGone, 1), p1)
  assert.equal(U.resolveMprisPlayer([p1, p2], null, 1), p1)
})

test('cyclePlayer steps forward and backward with wrap-around', () => {
  const p1 = { id: 1 }
  const p2 = { id: 2 }
  const p3 = { id: 3 }
  assert.equal(U.cyclePlayer([p1, p2, p3], p1, 1), p2)
  assert.equal(U.cyclePlayer([p1, p2, p3], p3, 1), p1)
  assert.equal(U.cyclePlayer([p1, p2, p3], p1, -1), p3)
  assert.equal(U.cyclePlayer([p1], p1, 1), p1)
  assert.equal(U.cyclePlayer([], null, 1), null)
})

test('goToSource handles SystemTrayItem activate, titles, aliases, and image://icon URLs', () => {
  let activated = false
  const trayItem = {
    id: 'chrome_status_icon_1',
    title: 'Discord',
    tooltipTitle: 'Vesktop',
    icon: 'image://icon/vesktop?path=/tmp/icons',
    onlyMenu: false,
    activate: () => { activated = true }
  }
  const targets = U.goToSource(trayItem)
  assert.equal(activated, true)
  assert.ok(targets.includes('vesktop'))
  assert.ok(targets.includes('discord'))
  assert.ok(!targets.includes('chrome_status_icon_1'))

  activated = false
  const focusTargets = U.goToSource(trayItem, false)
  assert.equal(activated, false)
  assert.ok(focusTargets.includes('vesktop'))
})

test('cleanMenuText strips Qt mnemonics and preserves escaped ampersands', () => {
  assert.equal(U.cleanMenuText('&Show Discord'), 'Show Discord')
  assert.equal(U.cleanMenuText('Rock && Roll (&1)'), 'Rock & Roll (1)')
  assert.equal(U.cleanMenuText(''), '')
})

test('isTrayItemHidden matches configured app ids and titles case-insensitively', () => {
  const item = { id: 'nm-applet', title: 'NetworkManager Applet', tooltipTitle: 'Wired connection' }
  assert.equal(U.isTrayItemHidden(item, ['blueman', 'NM-Applet']), true)
  assert.equal(U.isTrayItemHidden(item, ['networkmanager']), true)
  assert.equal(U.isTrayItemHidden(item, ['spotify', 'steam']), false)
  assert.equal(U.isTrayItemHidden(item, []), false)
})

test('parseOverlayPosition resolves edges and centres accurately', () => {
  const tr = U.parseOverlayPosition('top-right', 'bottom')
  assert.equal(tr.onTop, true)
  assert.equal(tr.onRight, true)
  assert.equal(tr.isVertCentre, false)
  assert.equal(tr.isHorizCentre, false)

  const tl = U.parseOverlayPosition('top-left', 'top-right')
  assert.equal(tl.onTop, true)
  assert.equal(tl.onLeft, true)
  assert.equal(tl.onRight, false)

  const br = U.parseOverlayPosition('bottom-right', 'top-right')
  assert.equal(br.onBottom, true)
  assert.equal(br.onRight, true)
  assert.equal(br.onLeft, false)

  const bl = U.parseOverlayPosition('bottom-left', 'top-right')
  assert.equal(bl.onBottom, true)
  assert.equal(bl.onLeft, true)
  assert.equal(bl.onRight, false)

  const bot = U.parseOverlayPosition('bottom', 'top-right')
  assert.equal(bot.onBottom, true)
  assert.equal(bot.isHorizCentre, true)

  const mid = U.parseOverlayPosition('centre', 'bottom')
  assert.equal(mid.isVertCentre, true)
  assert.equal(mid.isHorizCentre, true)
})

test('resolveOverlayScreens returns empty when inactive, all screens when allScreensMode, or active screen', () => {
  const s1 = { name: 'eDP-1' }
  const s2 = { name: 'HDMI-1' }
  const disconnected = { name: 'DP-9' }
  assert.deepEqual(Array.from(U.resolveOverlayScreens(false, false, s1, s2, [s1, s2])), [])
  assert.deepEqual(Array.from(U.resolveOverlayScreens(true, true, s1, s2, [s1, s2])), [s1, s2])
  assert.deepEqual(Array.from(U.resolveOverlayScreens(false, true, s2, s1, [s1, s2])), [s2])
  assert.deepEqual(Array.from(U.resolveOverlayScreens(false, true, disconnected, s2, [s1, s2])), [s1])
})




test('envChoice accepts allowed values case-insensitively and falls back', () => {
  assert.equal(U.envChoice('Right', ['left', 'right'], 'left'), 'right')
  assert.equal(U.envChoice(undefined, ['left', 'right'], 'left'), 'left')
  assert.equal(U.envChoice('top', ['left', 'right'], 'left'), 'left')
})

test('overlayMargins offsets past any visible bar', () => {
  const pos = U.parseOverlayPosition('top-left', 'top-right')
  const cfg = {
    hasTopBar: true,
    barHeight: 30,
    hasLeftBar: true,
    hasRightBar: false,
    barWidth: 40
  }
  assert.deepEqual({ ...U.overlayMargins(pos, 10, 20, cfg) },
    { top: 50, bottom: 0, left: 50, right: 0 })

  const bottomRight = U.parseOverlayPosition('bottom-right', 'top-right')
  assert.deepEqual({ ...U.overlayMargins(bottomRight, 10, 20, cfg) },
    { top: 0, bottom: 20, left: 0, right: 10 })
})

test('buildMonthGrid always fills six weeks and marks the current day', () => {
  // November 2026 starts on a Sunday, so six October days lead the grid.
  const cells = U.buildMonthGrid(2026, 10, 2026, 10, 15)
  assert.equal(cells.length, 42)
  assert.equal(cells[0].day, 26)
  assert.equal(cells[0].inMonth, false)
  assert.equal(cells[5].day, 31)
  assert.equal(cells[5].inMonth, false)
  assert.equal(cells[6].day, 1)
  assert.equal(cells[6].inMonth, true)
  assert.equal(cells[35].day, 30)
  assert.equal(cells[35].inMonth, true)
  assert.equal(cells[36].day, 1)
  assert.equal(cells[36].inMonth, false)
  assert.equal(cells[41].day, 6)
  assert.equal(cells[41].inMonth, false)
  assert.equal(cells.filter((cell) => cell.isCurrent).length, 1)
  assert.equal(cells[20].day, 15)
  assert.equal(cells[20].isCurrent, true)
})

test('buildMonthGrid fills short months with the next month', () => {
  // September 2026 needs five rows, so the sixth is all October.
  const cells = U.buildMonthGrid(2026, 8, 2026, 8, 1)
  assert.equal(cells.length, 42)
  assert.equal(cells[0].day, 31)
  assert.equal(cells[0].inMonth, false)
  assert.equal(cells[1].day, 1)
  assert.equal(cells[1].inMonth, true)
  assert.equal(cells[1].isCurrent, true)
  assert.equal(cells[30].day, 30)
  assert.equal(cells[30].inMonth, true)
  assert.equal(cells[31].day, 1)
  assert.equal(cells[31].inMonth, false)
  assert.equal(cells[41].day, 11)
  assert.equal(cells[41].inMonth, false)
})

test('buildMonthGrid pads a four-row February without changing the height', () => {
  // February 2027 starts on a Monday and has 28 days.
  const cells = U.buildMonthGrid(2027, 1, 2027, 1, 1)
  assert.equal(cells.length, 42)
  assert.equal(cells[0].day, 1)
  assert.equal(cells[0].inMonth, true)
  assert.equal(cells[27].day, 28)
  assert.equal(cells[27].inMonth, true)
  assert.equal(cells[28].day, 1)
  assert.equal(cells[28].inMonth, false)
  assert.equal(cells[41].day, 14)
  assert.equal(cells[41].inMonth, false)
})

test('buildMonthGrid only highlights today in the viewed month', () => {
  const otherMonth = U.buildMonthGrid(2026, 9, 2026, 10, 15)
  assert.equal(otherMonth.filter((cell) => cell.isCurrent).length, 0)
})

test('wifiSignalIcon steps with signal strength', () => {
  assert.equal(U.wifiSignalIcon(0), '\u{F092E}')
  assert.equal(U.wifiSignalIcon(0.1), '\u{F092F}')
  assert.equal(U.wifiSignalIcon(0.25), '\u{F091F}')
  assert.equal(U.wifiSignalIcon(0.5), '\u{F0922}')
  assert.equal(U.wifiSignalIcon(0.75), '\u{F0928}')
  assert.equal(U.wifiSignalIcon(1), '\u{F0928}')
  assert.equal(U.wifiSignalIcon(undefined), '\u{F092E}')
})
