pragma Singleton
pragma ComponentBehavior: Bound

import Quickshell
import Quickshell.Wayland
import Quickshell.Io
import QtQuick
import "../Utils.js" as Utils
import ".."

// Window activation with a native-first strategy:
//   1. Quickshell's `ToplevelManager` (`zwlr_foreign_toplevel_management`) when
//      the compositor exposes it — zero process spawns.
//   2. Otherwise the compositor's own IPC (MangoWC `mmsg`, Niri, Hyprland),
//      queried and scored in QML. This replaces the old fallback that shelled
//      out to a large inline Node script.
Singleton {
  id: root

  // Patterns for the in-flight IPC query, in preference order.
  property var _pendingPatterns: []
  // Runs when the in-flight query finds no window to raise.
  property var _pendingMiss: null

  Process {
    id: listProc
    stdout: StdioCollector {
      onStreamFinished: root._handleList(this.text)
    }
  }

  Process {
    id: focusProc
  }

  // Focus the window behind a notification / MPRIS player / app descriptor.
  function focusSource(source) {
    if (!source) return
    var targets = Utils.goToSource(source)
    if (targets && targets.length > 0) focus(targets)
  }

  // Raise the window matching `patterns`. `onMiss` runs when nothing matched,
  // so the caller can ask the application to show its own window.
  function focus(patterns, onMiss) {
    if (!patterns || patterns.length === 0) {
      if (onMiss) onMiss()
      return
    }

    // 1. Native foreign-toplevel path.
    var manager = typeof ToplevelManager !== "undefined" ? ToplevelManager : null
    if (manager && manager.toplevels) {
      var nativeBest = _bestMatch(manager.toplevels.values || [], null, patterns)
      if (nativeBest && typeof nativeBest.activate === "function") {
        nativeBest.activate()
        return
      }
    }

    // 2. Compositor IPC fallback.
    _focusViaIpc(patterns, onMiss)
  }

  function _focusViaIpc(patterns, onMiss) {
    root._pendingPatterns = patterns
    root._pendingMiss = onMiss || null
    var wm = Session.wm
    if (wm === "niri") listProc.exec(["niri", "msg", "--json", "windows"])
    else if (wm === "hyprland") listProc.exec(["hyprctl", "clients", "-j"])
    else listProc.exec(["mmsg", "get", "all-clients"])
  }

  function _handleList(text) {
    var patterns = root._pendingPatterns
    var onMiss = root._pendingMiss
    root._pendingPatterns = []
    root._pendingMiss = null
    if (!patterns || patterns.length === 0) return

    var wm = Session.wm
    var list = []
    try {
      var data = JSON.parse(text)
      if (wm === "niri" || wm === "hyprland") list = Array.isArray(data) ? data : []
      else list = (data && data.clients) ? data.clients : []
    } catch (e) {
      if (onMiss) onMiss()
      return
    }
    var best = _bestMatch(list, wm, patterns)
    if (best) _activate(best, wm)
    else if (onMiss) onMiss()
  }

  function _activate(win, wm) {
    if (wm === "niri") {
      focusProc.exec(["niri", "msg", "action", "focus-window", "--id", String(win.id)])
    } else if (wm === "hyprland") {
      if (win.address) focusProc.exec(["hyprctl", "dispatch", "focuswindow", "address:" + win.address])
    } else {
      focusProc.exec(["mmsg", "dispatch", "focusid", "client," + win.id])
    }
  }

  function _appIdOf(win, wm) {
    if (!win) return ""
    if (wm === null) return win.appId || win.app_id || ""
    if (wm === "niri") return win.app_id || win.appId || ""
    if (wm === "hyprland") return win.class || win.initialClass || ""
    return win.appid || win.app_id || win.class || ""
  }

  // Mirrors the previous Node scorer: exact appId > exact title > appId
  // substring > title substring, with earlier patterns preferred.
  function _matchScore(appId, title, patterns) {
    appId = (appId || "").toLowerCase()
    title = (title || "").toLowerCase()
    var best = 0
    for (var i = 0; i < patterns.length; i++) {
      var p = String(patterns[i]).toLowerCase()
      if (!p) continue
      var score = 0
      if (appId === p) score = 1000 - i
      else if (title === p) score = 900 - i
      else if (appId.indexOf(p) !== -1) score = 800 - i
      else if (title.indexOf(p) !== -1) score = 700 - i
      if (score > best) best = score
    }
    return best
  }

  function _bestMatch(list, wm, patterns) {
    var best = null
    var bestScore = 0
    for (var i = 0; i < list.length; i++) {
      var win = list[i]
      if (!win) continue
      var score = _matchScore(_appIdOf(win, wm), win.title || "", patterns)
      if (score > bestScore) {
        bestScore = score
        best = win
      }
    }
    return best
  }
}
