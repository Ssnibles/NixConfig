pragma ComponentBehavior: Bound
import Quickshell
import Quickshell.Wayland
import QtQuick
import ".."

// One frozen frame with the selection, the window highlight and the hint bar.
// Capture decisions stay in ScreenshotOverlay; this surface only draws and
// forwards pointer and key input.
PanelWindow {
  id: surface

  required property var overlay

  screen: surface.overlay.targetScreen

  anchors.top: true
  anchors.bottom: true
  anchors.left: true
  anchors.right: true
  color: "black"
  aboveWindows: true
  WlrLayershell.layer: WlrLayer.Overlay
  WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
  exclusionMode: ExclusionMode.Ignore

  readonly property var sel: surface.overlay.effectiveSelection
  readonly property bool hasSelection: surface.sel !== null
    && surface.sel.width >= 1
    && surface.sel.height >= 1

  readonly property var hovered: surface.overlay.hoveredWindow
  readonly property bool showHover: surface.hovered !== null
    && surface.overlay.tool !== "output"
    && !surface.hasSelection

  // The area kept at full brightness: the selection, or the window under the
  // pointer before a selection exists. One outline marks either.
  readonly property var hole: surface.hasSelection
    ? surface.sel
    : (surface.showHover ? surface.hovered : null)
  readonly property bool hasHole: surface.hole !== null
  readonly property real holeX: surface.hasHole ? surface.hole.x : 0
  readonly property real holeY: surface.hasHole ? surface.hole.y : 0
  readonly property real holeW: surface.hasHole ? surface.hole.width : 0
  readonly property real holeH: surface.hasHole ? surface.hole.height : 0

  readonly property color dimColour: Qt.rgba(0, 0, 0, Config.screenshotDimOpacity)
  readonly property string frozenUrl: "file://" + surface.overlay.frozenPath

  // Decoded once and uploaded once. The dimming is four bands around the hole
  // rather than a masked second copy of the frame.
  Image {
    anchors.fill: parent
    source: surface.frozenUrl
    fillMode: Image.Stretch
    asynchronous: false
    cache: false
  }

  Item {
    anchors.fill: parent
    visible: surface.hasHole

    Rectangle {
      x: 0
      y: 0
      width: surface.width
      height: surface.holeY
      color: surface.dimColour
    }

    Rectangle {
      x: 0
      y: surface.holeY + surface.holeH
      width: surface.width
      height: Math.max(0, surface.height - surface.holeY - surface.holeH)
      color: surface.dimColour
    }

    Rectangle {
      x: 0
      y: surface.holeY
      width: surface.holeX
      height: surface.holeH
      color: surface.dimColour
    }

    Rectangle {
      x: surface.holeX + surface.holeW
      y: surface.holeY
      width: Math.max(0, surface.width - surface.holeX - surface.holeW)
      height: surface.holeH
      color: surface.dimColour
    }
  }

  Rectangle {
    anchors.fill: parent
    visible: !surface.hasHole
    color: surface.dimColour
  }

  MouseArea {
    anchors.fill: parent
    hoverEnabled: true
    acceptedButtons: Qt.LeftButton | Qt.RightButton
    // The hover outline marks a click target, so keep the cursor steady.
    cursorShape: Qt.CrossCursor

    onPressed: function (mouse) {
      if (mouse.button === Qt.RightButton) {
        surface.overlay.cancel()
        return
      }
      surface.overlay.pointerPressed(mouse.x, mouse.y)
    }
    onPositionChanged: function (mouse) {
      surface.overlay.pointerMoved(mouse.x, mouse.y)
    }
    onReleased: function (mouse) {
      if (mouse.button !== Qt.LeftButton) return
      surface.overlay.pointerReleased()
    }
  }

  // Outline for whatever is about to be captured. The fill marks the window
  // preview, which only appears on hover.
  Rectangle {
    x: surface.holeX
    y: surface.holeY
    width: surface.holeW
    height: surface.holeH
    visible: surface.hasHole
    radius: surface.showHover ? Config.itemRadiusXs : 0
    antialiasing: true
    color: surface.showHover ? Qt.rgba(Colours.primary.r, Colours.primary.g, Colours.primary.b, 0.12) : "transparent"
    border.width: Config.borderWidthFocus
    border.color: Colours.primary
  }

  // Live size readout next to the cursor while dragging. A settled selection
  // shows its size in the hint bar instead.
  Card {
    id: sizePill

    readonly property int gap: Config.spaceSm

    visible: surface.hasSelection && surface.overlay.dragging
    x: Math.max(Config.spaceMd, Math.min(surface.holeX, surface.width - width - Config.spaceMd))
    y: surface.holeY > height + Config.spaceMd * 2
      ? surface.holeY - height - sizePill.gap
      : surface.holeY + sizePill.gap
    width: sizeText.implicitWidth + Config.spaceMd * 2
    height: sizeText.implicitHeight + Config.spaceXs * 2
    cardRadius: Config.itemRadiusXs
    cardColour: Colours.surfaceContainerHigh

    Text {
      id: sizeText
      anchors.centerIn: parent
      text: Math.round(surface.holeW) + " x " + Math.round(surface.holeH)
      color: Colours.contentSurface
      font.family: Session.monoFont
      font.pixelSize: Config.fontSizeSm
    }
  }

  Card {
    id: hintBar

    anchors.horizontalCenter: parent.horizontalCenter
    anchors.bottom: parent.bottom
    anchors.bottomMargin: Config.space2xl
    width: hintRow.implicitWidth + Config.spaceLg * 2
    height: Config.pillHeightHorizontal + Config.spaceMd * 2
    cardRadius: height / 2
    cardColour: Colours.surfaceContainerHigh

    // Swallow clicks on the bar itself so only the tool buttons act.
    MouseArea {
      anchors.fill: parent
      acceptedButtons: Qt.LeftButton | Qt.RightButton
      onPressed: function (mouse) {
        if (mouse.button === Qt.RightButton) surface.overlay.cancel()
        mouse.accepted = true
      }
    }

    Row {
      id: hintRow
      anchors.centerIn: parent
      spacing: Config.spaceMd

      Row {
        anchors.verticalCenter: parent.verticalCenter
        spacing: Config.space2xs

        Repeater {
          model: [
            { key: "region", label: "Region", shortcut: "R" },
            { key: "output", label: "Output", shortcut: "O" }
          ]

          delegate: Pill {
            id: toolButton

            required property var modelData

            readonly property bool current: surface.overlay.tool === toolButton.modelData.key

            padding: Config.spaceMd
            radius: Config.itemRadiusSm
            baseColour: toolButton.current ? Colours.primary : "transparent"
            hoverColour: toolButton.current ? Colours.primary : Colours.surfaceContainerHigh
            hoverHighlight: !toolButton.current
            borderColour: "transparent"
            clickable: true
            onClicked: surface.overlay.setTool(toolButton.modelData.key)

            Row {
              anchors.centerIn: parent
              spacing: Config.spaceSm

              Text {
                anchors.verticalCenter: parent.verticalCenter
                text: toolButton.modelData.label
                color: toolButton.current ? Colours.contentPrimary : Colours.contentSurfaceVariant
                font.family: Session.sansFont
                font.pixelSize: Config.fontSizeSm
              }

              Text {
                anchors.verticalCenter: parent.verticalCenter
                text: toolButton.modelData.shortcut
                color: toolButton.current ? Colours.contentPrimary : Colours.outline
                opacity: 0.7
                font.family: Session.monoFont
                font.pixelSize: Config.fontSizeXs
              }
            }
          }
        }
      }

      Rectangle {
        width: Config.borderWidth
        height: Config.pillHeightHorizontal - Config.spaceSm * 2
        anchors.verticalCenter: parent.verticalCenter
        color: Colours.outlineVariant
      }

      Text {
        anchors.verticalCenter: parent.verticalCenter
        // Live dimensions once something is selected, otherwise what the tool
        // is waiting for.
        text: surface.hasSelection
          ? Math.round(surface.holeW) + " x " + Math.round(surface.holeH)
          : (surface.overlay.tool === "output" ? "Whole output" : "Drag, or click a window")
        color: Colours.contentSurface
        font.family: surface.hasSelection ? Session.monoFont : Session.sansFont
        font.pixelSize: Config.fontSizeSm
      }

      Text {
        anchors.verticalCenter: parent.verticalCenter
        text: surface.overlay.captureMode === "text" ? "Text to clipboard" : "Image to clipboard"
        color: Colours.contentSurfaceVariant
        font.family: Session.sansFont
        font.pixelSize: Config.fontSizeSm
      }

      Text {
        anchors.verticalCenter: parent.verticalCenter
        text: "Esc or right-click cancels"
        color: Colours.contentSurfaceVariant
        font.family: Session.sansFont
        font.pixelSize: Config.fontSizeSm
      }
    }
  }

  Item {
    anchors.fill: parent
    focus: true

    Component.onCompleted: forceActiveFocus()

    Keys.onPressed: function (event) {
      if (event.key === Qt.Key_Escape) {
        surface.overlay.cancel()
        event.accepted = true
      } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter || event.key === Qt.Key_Space) {
        surface.overlay.confirm()
        event.accepted = true
      } else if (event.key === Qt.Key_R) {
        surface.overlay.setTool("region")
        event.accepted = true
      } else if (event.key === Qt.Key_O) {
        surface.overlay.setTool("output")
        event.accepted = true
      }
    }
  }
}
