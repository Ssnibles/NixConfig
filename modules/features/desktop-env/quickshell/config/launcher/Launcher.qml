pragma ComponentBehavior: Bound
import Quickshell
import Quickshell.Wayland
import Quickshell.Io
import QtQuick
import QtQuick.Layouts
import ".."
import "Calc.js" as Calc

// Minimal application launcher and calculator.
// Apps are read from the desktop entry files by launcher/desktop-entries.sh.
Scope {
  id: root

  property var allApps: []
  property var recents: []
  property var results: []
  property int selected: 0
  property string query: ""
  property bool actionMenuVisible: false
  property var actions: []
  property int actionSelected: 0
  property var actionItem: null
  // The panel outlives UiState.launcherVisible by one fade so it can close
  // smoothly. panelOpen stays true for the whole fade, so toggling `closing`
  // does not rebuild the window.
  property bool closing: false
  property bool panelOpen: false

  function open(): void {
    WmService.resolveTargetScreen(function(screen) {
      UiState.targetScreen = screen || Quickshell.screens[0]
      root.closeActions()
      root.query = ""
      // Re-sort with the latest recents even when the query was already empty.
      root.updateResults()
      root.refresh()
      root.closing = false
      root.panelOpen = true
      UiState.launcherVisible = true
    })
  }

  // Terminal and clipboard commands come from Config so the launcher is not
  // tied to kitty or wl-copy.
  function runShell(command: string, terminal: bool): void {
    var shell = ["sh", "-c", command]
    Quickshell.execDetached(terminal ? Config.cmdTerminal.concat(shell) : shell)
  }

  function runCopy(text: string): void {
    Quickshell.execDetached(Config.cmdClipboard.concat([text]))
  }

  function close(): void {
    root.closeActions()
    if (UiState.launcherVisible) root.closing = true
    UiState.launcherVisible = false
  }

  function appKey(item) {
    if (!item || item.kind === "calc") return ""
    return item.id || item.file || item.name || ""
  }

  function loadRecents() {
    var text = recentsFile.text()
    if (!text) {
      root.recents = []
      return
    }
    try {
      var parsed = JSON.parse(text)
      root.recents = Array.isArray(parsed)
        ? parsed.filter(function(key) { return typeof key === "string" && key !== "" })
        : []
    } catch (e) {
      console.warn("launcher: could not read recent apps:", e)
      root.recents = []
    }
  }

  function recordLaunch(item) {
    var key = root.appKey(item)
    if (key === "") return
    var list = root.recents.filter(function(existing) { return existing !== key })
    list.unshift(key)
    root.recents = list.slice(0, Config.launcherRecentCount)
    recentsFile.setText(JSON.stringify(root.recents))
  }

  function toggle(): void {
    if (UiState.launcherVisible) root.close()
    else root.open()
  }

  function move(delta: int): void {
    if (root.results.length === 0) return
    root.selected = Math.max(0, Math.min(root.results.length - 1, root.selected + delta))
  }

  function moveAction(delta: int): void {
    if (root.actions.length === 0) return
    root.actionSelected = Math.max(0, Math.min(root.actions.length - 1, root.actionSelected + delta))
  }

  function moveSelection(delta: int): void {
    if (root.actionMenuVisible) root.moveAction(delta)
    else root.move(delta)
  }

  function openActions(index: int): void {
    var item = root.results[index]
    if (!item) return

    var list = []
    if (item.kind === "calc") {
      list.push({ name: "Copy result", detail: item.name, copy: item.name })
      list.push({ name: "Copy expression", detail: root.query, copy: root.query })
    } else {
      var appActions = item.actions || []
      for (var i = 0; i < appActions.length; i++) {
        list.push({
          name: appActions[i].name,
          detail: appActions[i].exec || "",
          exec: appActions[i].exec || "",
          terminal: item.terminal === true
        })
      }
      if (item.exec) {
        list.push({ name: "Launch", detail: item.exec, exec: item.exec, terminal: item.terminal === true })
        list.push({ name: "Run in terminal", detail: item.exec, exec: item.exec, terminal: true })
        list.push({ name: "Copy command", detail: item.exec, copy: item.exec })
      }
      if (item.file) list.push({ name: "Copy desktop file path", detail: item.file, copy: item.file })
      if (item.id) list.push({ name: "Copy desktop ID", detail: item.id, copy: item.id })
    }

    if (list.length === 0) return
    root.actionItem = item
    root.actions = list
    root.actionSelected = 0
    root.actionMenuVisible = true
  }

  function closeActions(): void {
    root.actionMenuVisible = false
    root.actions = []
    root.actionSelected = 0
    root.actionItem = null
  }

  function executeAction(index: int): void {
    var action = root.actions[index]
    if (!action) return

    if (action.copy) runCopy(action.copy)
    else if (action.exec) {
      runShell(action.exec, action.terminal)
      root.recordLaunch(root.actionItem)
    }
    root.close()
  }

  function activate(withActions: bool): void {
    if (root.actionMenuVisible) {
      root.executeAction(root.actionSelected)
    } else if (withActions) {
      root.openActions(root.selected)
    } else {
      root.launch(root.selected)
    }
  }

  function refresh(): void {
    if (!appProc.running) appProc.running = true
  }

  function updateResults(): void {
    var q = root.query.trim().toLowerCase()
    var out = []

    // A valid expression becomes the first result, so Enter copies it.
    if (q !== "") {
      var value = Calc.evaluate(root.query)
      if (value !== null) {
        out.push({
          kind: "calc",
          name: Calc.format(value),
          comment: "Copy result",
          icon: ""
        })
      }
    }

    for (var i = 0; i < root.allApps.length; i++) {
      var app = root.allApps[i]
      var name = app.name.toLowerCase()
      var haystack = name + " " + (app.comment || "").toLowerCase()
      var score = -1
      if (q === "") score = 0
      else if (name.indexOf(q) === 0) score = 100 - name.length
      else if (name.indexOf(q) !== -1) score = 50 - name.length
      else if (haystack.indexOf(q) !== -1) score = 10
      if (score < 0) continue
      var recentIndex = root.recents.indexOf(root.appKey(app))
      out.push({
        kind: "app",
        name: app.name,
        comment: app.comment || "",
        icon: app.icon || "",
        exec: app.exec || "",
        terminal: app.terminal === true,
        actions: app.actions || [],
        file: app.file || "",
        id: app.id || "",
        score: score,
        recent: recentIndex >= 0 ? recentIndex : 9999
      })
    }

    var calcRows = []
    var appRows = []
    for (var j = 0; j < out.length; j++) {
      if (out[j].kind === "calc") calcRows.push(out[j])
      else appRows.push(out[j])
    }
    appRows.sort(function(a, b) {
      if (a.score !== b.score) return b.score - a.score
      if (a.recent !== b.recent) return a.recent - b.recent
      return a.name < b.name ? -1 : (a.name > b.name ? 1 : 0)
    })

    root.results = calcRows.concat(appRows).slice(0, Config.launcherMaxResults)
    root.selected = 0
  }

  function launch(index: int): void {
    var item = root.results[index]
    if (!item) return

    if (item.kind === "calc") {
      runCopy(item.name)
    } else if (item.exec) {
      runShell(item.exec, item.terminal)
      root.recordLaunch(item)
    }
    root.close()
  }

  onQueryChanged: {
    if (root.actionMenuVisible) root.closeActions()
    root.updateResults()
  }

  IpcHandler {
    target: "launcher"

    function toggle(): void {
      root.toggle()
    }

    function open(): void {
      root.open()
    }

    function close(): void {
      root.close()
    }
  }

  Process {
    id: appProc
    command: [ "bash", Quickshell.shellDir + "/launcher/desktop-entries.sh" ]
    stdout: StdioCollector {
      onStreamFinished: {
        var apps = []
        var text = this.text ? this.text.trim() : ""
        var lines = text === "" ? [] : text.split("\n")
        for (var i = 0; i < lines.length; i++) {
          if (lines[i] === "") continue
          try {
            apps.push(JSON.parse(lines[i]))
          } catch (e) {
            console.warn("launcher: bad desktop entry line:", lines[i])
          }
        }
        apps.sort(function(a, b) {
          return a.name < b.name ? -1 : (a.name > b.name ? 1 : 0)
        })
        root.allApps = apps
        root.updateResults()
      }
    }
  }

  FileView {
    id: recentsFile
    path: Quickshell.statePath("launcher-recents.json")
    // Read once at start-up, then write the whole list on each launch.
    blockLoading: true
    atomicWrites: true
    onSaveFailed: function(error) {
      console.warn("launcher: could not save recent apps:", error)
    }
  }

  Component.onCompleted: {
    root.loadRecents()
    root.refresh()
  }

  Variants {
    model: root.panelOpen && UiState.targetScreen ? [ UiState.targetScreen ] : []

    delegate: PanelWindow {
      id: panel
      required property var modelData
      screen: modelData

      anchors.top: true
      anchors.bottom: true
      anchors.left: true
      anchors.right: true
      color: "transparent"
      aboveWindows: true
      WlrLayershell.layer: WlrLayer.Overlay
      WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
      exclusionMode: ExclusionMode.Ignore
      visible: true

      property real panelOpacity: 0
      property real panelSlide: Config.overlaySlideOffset

      Component.onCompleted: {
        if (root.closing) exitAnim.start()
        else enterAnim.start()
      }

      Connections {
        target: root
        function onClosingChanged() {
          if (root.closing) {
            enterAnim.stop()
            exitAnim.start()
          } else if (root.panelOpen) {
            exitAnim.stop()
            enterAnim.restart()
          }
        }
      }

      ParallelAnimation {
        id: enterAnim
        NumberAnimation { target: panel; property: "panelOpacity"; to: 1; duration: Config.overlayOpenMs; easing.type: Easing.OutCubic }
        NumberAnimation { target: panel; property: "panelSlide"; to: 0; duration: Config.overlayOpenMs; easing.type: Easing.OutCubic }
      }

      ParallelAnimation {
        id: exitAnim
        NumberAnimation { target: panel; property: "panelOpacity"; to: 0; duration: Config.overlayCloseMs; easing.type: Easing.OutCubic }
        NumberAnimation { target: panel; property: "panelSlide"; to: Config.overlaySlideOffset; duration: Config.overlayCloseMs; easing.type: Easing.OutCubic }
        onFinished: {
          root.panelOpen = false
          root.closing = false
        }
      }

      MouseArea {
        anchors.fill: parent
        onClicked: root.close()
      }

      Card {
        width: Config.launcherWidth
        height: Config.launcherHeight
        anchors.centerIn: parent
        cardColour: Colours.surfaceContainerHigh
        cardRadius: Config.commandCentreRadius
        opacity: panel.panelOpacity
        transform: Translate { y: panel.panelSlide }

        MouseArea {
          anchors.fill: parent
          acceptedButtons: Qt.AllButtons
          onClicked: {}
        }

        ColumnLayout {
          anchors.fill: parent
          anchors.margins: Config.spaceLg
          spacing: Config.spaceLg

          Rectangle {
            Layout.fillWidth: true
            implicitHeight: Config.space2xl
            radius: height / 2
            color: Colours.surfaceContainerHighest
            border.width: Config.borderWidth
            border.color: input.activeFocus ? Colours.primary : Colours.outlineVariant

            TextInput {
              id: input
              anchors.fill: parent
              anchors.leftMargin: Config.spaceLg
              anchors.rightMargin: Config.spaceLg
              verticalAlignment: TextInput.AlignVCenter
              color: Colours.contentSurface
              selectionColor: Colours.primary
              selectedTextColor: Colours.contentPrimary
              font.family: Session.sansFont
              font.pixelSize: Config.fontSizeLg
              focus: true
              readOnly: root.actionMenuVisible
              onTextChanged: root.query = text
              Keys.onPressed: function(event) {
                if (event.modifiers & Qt.ControlModifier) {
                  if (event.key === Qt.Key_J) {
                    root.moveSelection(1)
                    event.accepted = true
                    return
                  }
                  if (event.key === Qt.Key_K) {
                    root.moveSelection(-1)
                    event.accepted = true
                    return
                  }
                  if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                    root.activate(true)
                    event.accepted = true
                    return
                  }
                }

                if (event.key === Qt.Key_Down) {
                  root.moveSelection(1)
                  event.accepted = true
                } else if (event.key === Qt.Key_Up) {
                  root.moveSelection(-1)
                  event.accepted = true
                } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                  root.activate(false)
                  event.accepted = true
                } else if (event.key === Qt.Key_Escape) {
                  if (root.actionMenuVisible) root.closeActions()
                  else root.close()
                  event.accepted = true
                }
              }
              Component.onCompleted: forceActiveFocus()
            }

            Text {
              anchors.verticalCenter: parent.verticalCenter
              anchors.left: parent.left
              anchors.leftMargin: Config.spaceLg
              visible: input.text === ""
              text: "Search apps or calculate"
              color: Colours.contentSurfaceVariant
              font.family: Session.sansFont
              font.pixelSize: Config.fontSizeLg
            }
          }

          Text {
            Layout.fillWidth: true
            visible: root.actionMenuVisible
            text: root.actionItem ? (root.actionItem.kind === "calc" ? "Calculator actions" : "Actions for " + root.actionItem.name) : "Actions"
            color: Colours.contentSurfaceVariant
            font.family: Session.sansFont
            font.pixelSize: Config.fontSizeSm
            leftPadding: Config.spaceXs
          }

          Item {
            Layout.fillWidth: true
            Layout.fillHeight: true

            ListView {
              id: list
              visible: !root.actionMenuVisible
              anchors.fill: parent
              clip: true
              model: root.results
              currentIndex: root.selected
              interactive: true
              boundsBehavior: Flickable.StopAtBounds
              onCurrentIndexChanged: positionViewAtIndex(currentIndex, ListView.Contain)

              delegate: Rectangle {
                id: row
                required property var modelData
                required property int index

                width: list.width - resultsBar.gutter
                height: row.modelData.kind === "calc" ? (root.results.length === 1 ? list.height : Config.space3xl + Config.iconSizeXl) : Config.space2xl + Config.spaceSm
                radius: Config.itemRadiusMd
                color: (index === root.selected && !(row.modelData.kind === "calc" && root.results.length === 1)) ? Colours.primaryContainer : "transparent"

                RowLayout {
                  anchors.fill: parent
                  anchors.leftMargin: Config.spaceLg
                  anchors.rightMargin: Config.spaceLg
                  spacing: Config.spaceMd
                  visible: row.modelData.kind !== "calc"

                  Image {
                    Layout.preferredWidth: Config.iconSizeXl
                    Layout.preferredHeight: Config.iconSizeXl
                    source: {
                      if (!row.modelData.icon) return ""
                      if (row.modelData.icon.charAt(0) === "/") return "file://" + row.modelData.icon
                      return Quickshell.iconPath(row.modelData.icon, true)
                    }
                    visible: row.modelData.icon !== ""
                    smooth: true
                  }

                  Text {
                    visible: !row.modelData.icon
                    Layout.preferredWidth: Config.iconSizeXl
                    horizontalAlignment: Text.AlignHCenter
                    text: row.modelData.kind === "calc" ? "=" : "•"
                    color: index === root.selected ? Colours.contentPrimaryContainer : Colours.primary
                    font.family: Session.monoFont
                    font.pixelSize: Config.iconSizeMd
                  }

                  ColumnLayout {
                    Layout.fillWidth: true
                    spacing: Config.spaceXs

                    Text {
                      Layout.fillWidth: true
                      text: row.modelData.name
                      color: index === root.selected ? Colours.contentPrimaryContainer : Colours.contentSurface
                      font.family: Session.sansFont
                      font.pixelSize: Config.fontSizeLg
                      elide: Text.ElideRight
                    }

                    Text {
                      Layout.fillWidth: true
                      visible: text !== ""
                      text: row.modelData.comment
                      color: index === root.selected ? Colours.contentPrimaryContainer : Colours.contentSurfaceVariant
                      font.family: Session.sansFont
                      font.pixelSize: Config.fontSizeXs
                      elide: Text.ElideRight
                    }
                  }
                }

                Column {
                  visible: row.modelData.kind === "calc"
                  anchors.centerIn: parent
                  spacing: Config.space2xs

                  Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: row.modelData.name
                    color: index === root.selected ? Colours.contentPrimaryContainer : Colours.contentSurface
                    font.family: Session.sansFont
                    font.pixelSize: root.results.length === 1 ? Config.fontSize3xl : Config.fontSize2xl
                    font.bold: true
                  }

                  Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: row.modelData.comment
                    color: index === root.selected ? Colours.contentPrimaryContainer : Colours.contentSurfaceVariant
                    font.family: Session.sansFont
                    font.pixelSize: Config.fontSizeXs
                  }
                }

                MouseArea {
                  anchors.fill: parent
                  hoverEnabled: true
                  onEntered: root.selected = row.index
                  onClicked: root.launch(row.index)
                }
              }
            }

            ThinScrollBar {
              id: resultsBar
              view: list
            }

            ListView {
              id: actionList
              visible: root.actionMenuVisible
              anchors.fill: parent
              clip: true
              model: root.actions
              currentIndex: root.actionSelected
              interactive: true
              boundsBehavior: Flickable.StopAtBounds
              onCurrentIndexChanged: positionViewAtIndex(currentIndex, ListView.Contain)

              delegate: Rectangle {
                id: actionRow
                required property var modelData
                required property int index

                width: actionList.width - actionsBar.gutter
                height: Config.space2xl + Config.spaceSm
                radius: Config.itemRadiusMd
                color: index === root.actionSelected ? Colours.primaryContainer : "transparent"

                RowLayout {
                  anchors.fill: parent
                  anchors.leftMargin: Config.spaceLg
                  anchors.rightMargin: Config.spaceLg
                  spacing: Config.spaceMd

                  Text {
                    Layout.preferredWidth: Config.spaceLg
                    horizontalAlignment: Text.AlignHCenter
                    text: "•"
                    color: index === root.actionSelected ? Colours.contentPrimaryContainer : Colours.primary
                    font.family: Session.monoFont
                    font.pixelSize: Config.fontSizeMd
                  }

                  ColumnLayout {
                    Layout.fillWidth: true
                    spacing: Config.spaceXs

                    Text {
                      Layout.fillWidth: true
                      text: actionRow.modelData.name
                      color: index === root.actionSelected ? Colours.contentPrimaryContainer : Colours.contentSurface
                      font.family: Session.sansFont
                      font.pixelSize: Config.fontSizeLg
                      elide: Text.ElideRight
                    }

                    Text {
                      Layout.fillWidth: true
                      visible: text !== ""
                      text: actionRow.modelData.detail || ""
                      color: index === root.actionSelected ? Colours.contentPrimaryContainer : Colours.contentSurfaceVariant
                      font.family: Session.sansFont
                      font.pixelSize: Config.fontSizeXs
                      elide: Text.ElideRight
                    }
                  }
                }

                MouseArea {
                  anchors.fill: parent
                  hoverEnabled: true
                  onEntered: root.actionSelected = actionRow.index
                  onClicked: root.executeAction(actionRow.index)
                }
              }
            }

            ThinScrollBar {
              id: actionsBar
              view: actionList
            }

            EmptyState {
              anchors.centerIn: parent
              visible: !root.actionMenuVisible && root.results.length === 0
              label: "No matches"
            }
          }
        }
      }
    }
  }
}
