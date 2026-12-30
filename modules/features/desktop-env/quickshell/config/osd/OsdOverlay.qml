pragma ComponentBehavior: Bound
import Quickshell
import Quickshell.Wayland
import QtQuick
import QtQuick.Layouts
import "../Utils.js" as Utils
import ".."

// Floating On-Screen Display (OSD) pill for volume, microphone mute, and
// screen brightness changes, driven by SystemService and configurable via Config.
Scope {
  id: root

  property bool closing: false
  readonly property bool active: Config.osdEnabled && (SystemService.osdVisible || root.closing)
  property var _screen: null

  Connections {
    target: SystemService
    function onOsdVisibleChanged() {
      if (SystemService.osdVisible) {
        closeTimer.stop()
        root.closing = false
        if (!root._screen) {
          root._screen = Utils.resolveActiveScreen(UiState.targetScreen, UiState.lastActiveScreen, Quickshell.screens)
        }
      } else if (root.active) {
        root.closing = true
        closeTimer.restart()
      }
    }
  }

  Timer {
    id: closeTimer
    interval: Config.animNormalMs
    repeat: false
    onTriggered: {
      root.closing = false
      root._screen = null
    }
  }

  readonly property var targetScreens: Utils.resolveOverlayScreens(
    Config.osdAllScreens,
    root.active,
    root._screen,
    UiState.lastActiveScreen,
    Quickshell.screens
  )

  Variants {
    model: root.targetScreens

    PanelWindow {
      id: panel
      required property var modelData
      screen: modelData

      WlrLayershell.layer: WlrLayer.Overlay
      exclusionMode: ExclusionMode.Ignore
      aboveWindows: true
      focusable: false

      readonly property var pos: Utils.parseOverlayPosition(Config.osdPosition, "bottom")
      readonly property var insets: Utils.overlayMargins(panel.pos, Config.osdMarginX, Config.osdMarginY, Session.barGeometry)

      anchors {
        top: panel.pos.onTop
        bottom: panel.pos.onBottom
        left: panel.pos.onLeft
        right: panel.pos.onRight
      }

      margins {
        top: panel.insets.top
        bottom: panel.insets.bottom
        left: panel.insets.left
        right: panel.insets.right
      }

      implicitWidth: Config.osdWidth + Config.spaceLg * 2
      implicitHeight: Config.osdHeight + Config.spaceLg * 2
      color: "transparent"
      visible: root.active

      mask: Region { item: osdCard }

      // Starts at zero and flips once on completion so the entry fade runs.
      property real revealProgress: 0
      Component.onCompleted: revealProgress = 1

      readonly property bool revealing: panel.revealProgress > 0 && !root.closing
      readonly property real targetOpacity: revealing ? panel.revealProgress : 0.0
      readonly property real slideDir: panel.pos.onTop ? -Config.osdSlideOffset : Config.osdSlideOffset
      readonly property real targetSlide: revealing ? panel.slideDir * (1 - panel.revealProgress) : panel.slideDir

      readonly property color activeAccent: {
        if (SystemService.osdMuted) return Colours.error
        if (SystemService.osdKind === "brightness") return Colours.warning
        return Colours.primary
      }

      Card {
        id: osdCard
        width: Config.osdWidth
        height: Config.osdHeight
        anchors.centerIn: parent
        cardRadius: Config.osdRadius >= 0 ? Config.osdRadius : (Config.osdHeight / 2)
        cardColour: Colours.surfaceContainerHigh
        borderColour: SystemService.osdMuted ? Colours.error : Colours.outlineVariant
        opacity: panel.targetOpacity
        Behavior on opacity { NumberAnimation { duration: Config.animNormalMs; easing.type: Easing.OutCubic } }

        transform: Translate {
          y: panel.targetSlide
          Behavior on y { NumberAnimation { duration: Config.animSmoothMs; easing.type: Easing.OutCubic } }
        }

        RowLayout {
          id: osdRow
          anchors.fill: parent
          anchors.leftMargin: Config.spaceLg
          anchors.rightMargin: Config.spaceLg
          spacing: Config.spaceMd

          // Width of the fixed label column, measured below.
          readonly property real labelColumnWidth: Math.ceil(labelSizer.implicitWidth)

          Text {
            text: SystemService.osdIcon
            color: panel.activeAccent
            font.family: Session.monoFont
            font.pixelSize: Config.iconSizeLg
            Layout.alignment: Qt.AlignVCenter
            Behavior on color { ColorAnimation { duration: Config.animFastMs } }
          }

          Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: Config.spaceMd
            Layout.alignment: Qt.AlignVCenter
            radius: Config.itemRadiusXs
            color: Colours.surfaceContainerHighest
            border.width: Config.borderWidth
            border.color: Colours.outlineVariant

            Rectangle {
              anchors.left: parent.left
              anchors.top: parent.top
              anchors.bottom: parent.bottom
              // Bound first, animated after: the bar appears at its position
              // instead of growing from zero when the OSD opens.
              property real shownValue: Math.max(0, Math.min(1.0, SystemService.osdValue))
              Behavior on shownValue {
                NumberAnimation { duration: Config.animNormalMs; easing.type: Easing.OutCubic }
              }
              width: Math.round(parent.width * shownValue)
              radius: Config.itemRadiusXs
              color: panel.activeAccent
              Behavior on color { ColorAnimation { duration: Config.animFastMs } }
            }
          }

          // Fixed, right aligned column sized to the widest value ("000%"
          // covers 100% and the 150% volume ceiling), so the progress bar keeps
          // the same length as the digits change.
          Text {
            id: osdLabelText
            text: SystemService.osdLabel
            color: SystemService.osdMuted ? Colours.error : Colours.contentSurface
            font.family: Session.monoFont
            font.pixelSize: Config.fontSizeMd
            font.bold: true
            Layout.minimumWidth: osdRow.labelColumnWidth
            Layout.preferredWidth: osdRow.labelColumnWidth
            Layout.maximumWidth: osdRow.labelColumnWidth
            horizontalAlignment: Text.AlignRight
            Layout.alignment: Qt.AlignVCenter
          }

          // Hidden twin: measures the widest value with the same font. Layouts
          // skip invisible items, so it costs no space.
          Text {
            id: labelSizer
            visible: false
            text: "000%"
            font: osdLabelText.font
          }
        }
      }
    }
  }
}
