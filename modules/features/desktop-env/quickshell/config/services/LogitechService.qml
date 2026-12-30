pragma Singleton
pragma ComponentBehavior: Bound

import Quickshell
import Quickshell.Io
import QtQuick
import ".."

// Logitech peripheral state from the OpenLogi agent. The agent owns HID++, so
// battery readings come from its JSON API rather than a second hidraw client.
// Devices that report only a coarse level, and not a percentage, are skipped.
Singleton {
  id: root

  property var devices: []

  // When the last query finished, in ms. See refreshIfStale.
  property double _lastFetch: 0
  // Consecutive queries that came back without a battery reading.
  property int _misses: 0

  // OpenLogi is only installed on hosts that need it, so the shell checks for
  // the CLI once instead of polling a missing binary on every machine.
  property bool cliAvailable: false

  // Online devices with a numeric battery reading, lowest charge first.
  readonly property var batteryDevices: {
    var list = []
    for (var i = 0; i < root.devices.length; i++) {
      var device = root.devices[i]
      if (!device || !device.online || !device.battery) continue
      var pct = device.battery.percentage
      if (pct === null || pct === undefined) continue
      list.push({
        "name": device.name || "Logitech device",
        "percentage": pct,
        "charging": root._charging(device.battery.status),
        "status": device.battery.status || "unknown"
      })
    }
    list.sort(function(a, b) { return a.percentage - b.percentage })
    return list
  }

  readonly property bool present: root.cliAvailable && root.batteryDevices.length > 0
  readonly property var lowest: root.present ? root.batteryDevices[0] : null
  readonly property int percentage: root.lowest ? root.lowest.percentage : 0
  readonly property bool charging: root.lowest ? root.lowest.charging : false

  // MDI mouse glyph. The label and colour carry the charge.
  readonly property string icon: root.present ? "\u{F037D}" : ""
  readonly property string label: root.present ? root.percentage + "%" : ""

  readonly property color colour: {
    if (!root.present) return Colours.contentSurface
    if (root.charging) return Colours.success
    if (root.percentage <= 15) return Colours.error
    if (root.percentage <= 30) return Colours.warning
    return Colours.contentSurface
  }

  readonly property string title: {
    if (!root.present) return "No Logitech devices"
    if (root.batteryDevices.length === 1) return root.batteryDevices[0].name
    return root.batteryDevices.length + " Logitech devices"
  }

  readonly property var details: {
    if (!root.present) return []
    if (root.batteryDevices.length === 1) {
      var device = root.batteryDevices[0]
      return [device.percentage + "% · " + root._statusText(device.status), "Left click · Open OpenLogi"]
    }
    var lines = []
    for (var i = 0; i < root.batteryDevices.length; i++) {
      var entry = root.batteryDevices[i]
      lines.push(entry.name + " · " + entry.percentage + "%" + (entry.charging ? " charging" : ""))
    }
    lines.push("Left click · Open OpenLogi")
    return lines
  }

  function _charging(status) {
    return status === "charging" || status === "charging_slow"
  }

  function _statusText(status) {
    switch (status) {
      case "charging":      return "Charging"
      case "charging_slow": return "Charging slowly"
      case "full":          return "Full"
      case "error":         return "Charge error"
      case "discharging":   return "Discharging"
      default:              return "On battery"
    }
  }

  function openApp() {
    Quickshell.execDetached(Config.cmdOpenLogi)
  }

  function refresh() {
    if (!root.cliAvailable || devicesProc.running) return
    devicesProc.running = true
  }

  // A surface that shows the devices calls this when it appears, so the reading
  // is current without a fast background poll. The threshold stops a pointer
  // moving across the bar from spawning the CLI on every hover.
  function refreshIfStale(maxAgeMs) {
    if (!root.cliAvailable || devicesProc.running) return
    if (Date.now() - root._lastFetch < maxAgeMs) return
    root.refresh()
  }

  Process {
    id: probeProc
    command: [ "/bin/sh", "-c", "command -v openlogi" ]
    running: true

    onExited: function(exitCode) {
      root.cliAvailable = exitCode === 0
      if (root.cliAvailable) root.refresh()
    }
  }

  // The agent starts with the session, so the first attempts are quick. After
  // that the cadence is slow while a reading is on screen and one minute while
  // there is nothing, so an agent that came up late, or a peripheral that woke
  // up, fills back in without polling hard all day.
  Timer {
    id: pollTimer
    repeat: false
    onTriggered: root.refresh()
  }

  function _scheduleNext() {
    if (!root.cliAvailable) return
    root._misses = root.present ? 0 : root._misses + 1
    pollTimer.interval = root.present
      ? Config.logitechPollMs
      : (root._misses < 12 ? 5000 : 60000)
    pollTimer.restart()
  }

  Process {
    id: devicesProc
    command: ["openlogi", "api", "devices"]

    stdout: StdioCollector {
      onStreamFinished: root._consume(this.text)
    }

    onExited: function(exitCode) {
      root._lastFetch = Date.now()
      // A failed call means the agent is down, so clear rather than keep a
      // stale percentage in the bar.
      if (exitCode !== 0) root.devices = []
      root._scheduleNext()
    }
  }

  function _consume(text) {
    if (!text) {
      root.devices = []
      return
    }
    try {
      var reply = JSON.parse(text)
      if (reply && reply.schema_version === 1 && reply.ok === true && reply.data) {
        root.devices = reply.data.devices || []
        return
      }
    } catch (e) {}
    root.devices = []
  }
}
