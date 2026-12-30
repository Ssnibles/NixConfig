pragma Singleton
pragma ComponentBehavior: Bound

import Quickshell
import Quickshell.Io
import QtQuick
import ".."

// Palette sampled from the current cover art, so the bento media card can tint
// its text, controls and seek bar from the artwork.
//
// Sampling shells out to ImageMagick on the local copy MediaService caches
// rather than going through Qt's image pipeline. Qt only reads the formats its
// plugin path happens to provide (WebP artwork failed outright), and a process
// returns one plain result per file, with no async signal whose provenance has
// to be guessed. Results are cached per file, so a cover keeps its colours for
// the rest of the session.
Singleton {
  id: root

  readonly property string artFile: MediaService.artFile
  readonly property bool hasArt: MediaService.artSource !== ""

  property var _cache: ({})
  property var _attempts: ({})
  property var _queue: []
  property string _probing: ""

  // The file the card is showing colours for. It survives a track change until
  // the new artwork resolves, so the card does not flash the theme in between.
  property string _shown: ""
  property var _lastPalette: root.fallback

  readonly property var fallback: ({
    accent: Colours.primary,
    onAccent: Colours.contentPrimary,
    text: Colours.contentSurface,
    detail: Colours.contentSurfaceVariant,
    track: Colours.surfaceContainerHighest,
    trackStrong: Colours.surfaceContainerHigh,
    pill: Colours.surfaceContainerHighest,
    pillStrong: Colours.surfaceContainerHigh
  })

  readonly property var palette: root._cache[root._shown] !== undefined
    ? root._cache[root._shown]
    : root._lastPalette

  onArtFileChanged: {
    if (root.artFile === "") return
    artGoneTimer.stop()
    root._shown = root.artFile
    // Only the cover on screen is worth sampling, so older queued files go.
    root._queue = []
    root.enqueue(root.artFile)
  }

  onHasArtChanged: {
    if (root.hasArt) artGoneTimer.stop()
    else artGoneTimer.restart()
  }

  Component.onCompleted: {
    if (root.artFile === "") return
    root._shown = root.artFile
    root.enqueue(root.artFile)
  }

  function enqueue(file) {
    if (file === "" || root._cache[file] !== undefined) return
    if (root._probing === file || root._queue.indexOf(file) !== -1) return
    // Only a local copy can be read; a provider URL is not a file.
    if (file.indexOf("file://") !== 0) return
    root._queue.push(file)
    root.sample()
  }

  // One probe at a time, so the result can only belong to the file being read.
  function sample() {
    if (root._probing !== "" || root._queue.length === 0) return
    root._probing = root._queue.shift()
    probeTimeout.restart()
    // A 32px copy carries the dominant hue and is cheap enough per track.
    // Transparent artwork is composited over mid grey so the gaps do not read
    // as black.
    probe.exec([
      "magick", root.localPath(root._probing),
      "-background", "#808080", "-alpha", "remove", "-alpha", "off",
      "-thumbnail", "32x32!", "-colors", "16", "-depth", "8",
      "-format", "%c", "histogram:info:-"
    ])
  }

  function localPath(file) {
    return file.slice(7)
  }

  function finish(exitCode, output) {
    probeTimeout.stop()
    var file = root._probing
    root._probing = ""

    if (file !== "") {
      if (exitCode === 0) {
        root.store(file, root.parse(output))
      } else {
        // A player can point at artwork it is still writing, so a failed read
        // is retried before the cover is written off to the theme palette.
        var tries = (root._attempts[file] || 0) + 1
        if (tries < 3) {
          root._attempts[file] = tries
          retryTimer.file = file
          retryTimer.restart()
        } else {
          delete root._attempts[file]
          root.store(file, [])
        }
      }
    }
    root.sample()
  }

  // "  184: (10,10,10) #0A0A0A grey4" becomes { count, r, g, b }
  function parse(output) {
    var colours = []
    var lines = output.split("\n")
    for (var i = 0; i < lines.length; i++) {
      var match = /^\s*(\d+):\s*\(\s*([\d.]+)\s*,\s*([\d.]+)\s*,\s*([\d.]+)/.exec(lines[i])
      if (!match) continue
      colours.push({
        count: parseInt(match[1], 10),
        r: Number(match[2]) / 255,
        g: Number(match[3]) / 255,
        b: Number(match[4]) / 255
      })
    }
    return colours
  }

  function toHsl(colour) {
    var max = Math.max(colour.r, colour.g, colour.b)
    var min = Math.min(colour.r, colour.g, colour.b)
    var lightness = (max + min) / 2
    var delta = max - min
    if (delta <= 0) return { hue: 0, saturation: 0, lightness: lightness }

    var saturation = lightness > 0.5
      ? delta / (2 - max - min)
      : delta / (max + min)
    var hue
    if (max === colour.r) hue = ((colour.g - colour.b) / delta + (colour.g < colour.b ? 6 : 0)) / 6
    else if (max === colour.g) hue = ((colour.b - colour.r) / delta + 2) / 6
    else hue = ((colour.r - colour.g) / delta + 4) / 6
    return { hue: hue, saturation: saturation, lightness: lightness }
  }

  function store(file, colours) {
    if (file === "") return
    var next = {}
    for (var key in root._cache) next[key] = root._cache[key]
    next[file] = root.buildPalette(colours)
    var keys = Object.keys(next)
    if (keys.length > 24) delete next[keys[0]]
    root._cache = next
    if (file === root._shown) root._lastPalette = next[file]
  }

  // Builds a palette that works on a dark theme: one accent at a fixed
  // lightness, tinted text, and quiet surfaces that follow the cover's own
  // lightness so they stay visible over the scrimmed artwork.
  function buildPalette(colours) {
    if (!colours || colours.length === 0) return root.fallback

    var total = 0
    for (var i = 0; i < colours.length; i++) total += colours[i].count
    if (total === 0) return root.fallback

    var best = null
    var bestScore = 0
    var lightnessSum = 0
    for (var j = 0; j < colours.length; j++) {
      var hsl = root.toHsl(colours[j])
      lightnessSum += hsl.lightness * colours[j].count
      if (hsl.saturation < 0.15) continue
      if (hsl.lightness < 0.1 || hsl.lightness > 0.92) continue
      // Weight the pick by area so a small bright logo cannot outvote the
      // sleeve, and prefer mid lightness, where an accent reads best.
      var score = Math.sqrt(colours[j].count / total)
        * hsl.saturation
        * (1 - Math.abs(hsl.lightness - 0.5))
      if (score > bestScore) {
        bestScore = score
        best = hsl
      }
    }

    var lightCover = lightnessSum / total > 0.62
    if (!best) return root.neutral(lightCover)

    var hue = best.hue
    var saturation = best.saturation

    // The scrim above the text always leaves a mid-to-dark background, even on
    // a near-white cover, so the text stays light. The tint is kept low: a
    // strong tint of a muted cover (beige, sepia) blends into the artwork.
    return {
      accent: Qt.hsla(hue, Math.max(0.45, Math.min(0.85, saturation)), 0.62, 1),
      onAccent: Qt.hsla(hue, 0.35, 0.12, 1),
      text: Qt.hsla(hue, Math.min(0.18, saturation), 0.97, 1),
      detail: Qt.hsla(hue, Math.min(0.16, saturation), 0.84, 1),
      track: lightCover ? Qt.hsla(hue, 0.22, 0.82, 1) : Qt.hsla(hue, 0.28, 0.24, 1),
      trackStrong: lightCover ? Qt.hsla(hue, 0.26, 0.7, 1) : Qt.hsla(hue, 0.32, 0.36, 1),
      // Chips stay dark so the light detail text sits on them.
      pill: Qt.hsla(hue, 0.28, 0.22, 1),
      pillStrong: Qt.hsla(hue, 0.32, 0.34, 1)
    }
  }

  // Greyscale artwork has no hue to sample, and reading one from a near-grey
  // only picks up 8-bit rounding noise, which used to paint grey covers in
  // vivid red or blue. The card keeps the cover's lightness with the tint
  // removed instead.
  function neutral(lightCover) {
    return {
      accent: Qt.hsla(0, 0, 0.62, 1),
      onAccent: Qt.hsla(0, 0, 0.12, 1),
      text: Qt.hsla(0, 0, 0.97, 1),
      detail: Qt.hsla(0, 0, 0.84, 1),
      track: Qt.hsla(0, 0, lightCover ? 0.82 : 0.24, 1),
      trackStrong: Qt.hsla(0, 0, lightCover ? 0.7 : 0.36, 1),
      pill: Qt.hsla(0, 0, 0.22, 1),
      pillStrong: Qt.hsla(0, 0, 0.34, 1)
    }
  }

  // A track change clears artFile before the new one lands, so the tint is only
  // dropped once the card has had no artwork at all for a moment.
  Timer {
    id: artGoneTimer
    interval: 300
    repeat: false
    onTriggered: {
      if (root.hasArt) return
      root._shown = ""
      root._lastPalette = root.fallback
    }
  }

  Timer {
    id: retryTimer
    interval: 500
    repeat: false
    property string file: ""
    onTriggered: {
      if (retryTimer.file === root._shown) root.enqueue(retryTimer.file)
    }
  }

  // Releases the queue if ImageMagick never answers (a stalled read, or a file
  // that grows while it is read).
  Timer {
    id: probeTimeout
    interval: 5000
    repeat: false
    onTriggered: {
      if (probe.running) probe.signal(9)
    }
  }

  Process {
    id: probe
    stdout: StdioCollector {
      id: collector
    }
    onExited: function(exitCode) { root.finish(exitCode, collector.text) }
  }
}
