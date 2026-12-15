pragma ComponentBehavior: Bound
import Quickshell
import Quickshell.Wayland
import QtQuick
import "../Utils.js" as Utils
import ".."

Scope {
  id: root

  readonly property string position: Config.notifPosition

  // Non-all-screens mode: freeze onto the active screen when a toast appears so
  // notifications follow the user without jumping around while they are shown.
  property var _screen: null
  readonly property int activeCount: NotificationService.activeModel.count

  onActiveCountChanged: {
    if (activeCount > 0) {
      if (!root._screen) {
        root._screen = UiState.lastActiveScreen || (Quickshell.screens.length > 0 ? Quickshell.screens[0] : null)
      }
    } else {
      root._screen = null
    }
  }

  // A toast mapped during a capture is stacked above the frozen frame, so hold
  // them for the capture and let them out a second after it closes.
  readonly property int releaseDelayMs: 1000

  Timer {
    id: releaseTimer
    interval: root.releaseDelayMs
    onTriggered: NotificationService.held = false
  }

  Connections {
    target: UiState

    function onCaptureActiveChanged() {
      if (UiState.captureActive) {
        releaseTimer.stop()
        NotificationService.held = true
      } else {
        // Let the desktop settle before the held cards appear.
        releaseTimer.restart()
      }
    }
  }

  readonly property var targetScreens: Utils.resolveOverlayScreens(
    Config.notifAllScreens,
    root.activeCount > 0,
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

      // Top layer, so the frozen capture frame on the overlay layer always
      // covers a toast that slips through.
      WlrLayershell.layer: WlrLayer.Top
      exclusionMode: ExclusionMode.Ignore

      readonly property var pos: Utils.parseOverlayPosition(root.position, "top-right")
      readonly property var insets: Utils.overlayMargins(panel.pos, Config.notifMarginX, Config.notifMarginY, Session.barGeometry)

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

      implicitWidth: Config.notifWidth + Config.notifCardMargins * 2
      implicitHeight: notifList.contentHeight + Config.notifCardMargins * 2
      color: "transparent"
      visible: root.activeCount > 0 && !NotificationService.held

      mask: Region { item: notifList }

      ListView {
        id: notifList
        width: parent.width - Config.notifCardMargins * 2
        height: contentHeight
        spacing: Config.notifSpacing
        interactive: false
        clip: false
        model: NotificationService.activeModel

        anchors.margins: Config.notifCardMargins
        anchors.top: panel.pos.onTop ? parent.top : undefined
        anchors.bottom: panel.pos.onBottom ? parent.bottom : undefined
        anchors.verticalCenter: panel.pos.isVertCentre ? parent.verticalCenter : undefined
        anchors.horizontalCenter: parent.horizontalCenter

        delegate: NotificationCard {
          width: notifList.width
          animateEntry: true
        }

        add: Transition {
          NumberAnimation { property: "opacity"; from: 0; duration: Config.notifAnimMs; easing.type: Easing.OutCubic }
        }

        displaced: Transition {
          NumberAnimation { properties: "x,y"; duration: Config.notifAnimMs; easing.type: Easing.OutCubic }
        }

        remove: Transition {
          NumberAnimation { property: "opacity"; to: 0; duration: Config.animFastMs; easing.type: Easing.InCubic }
        }
      }
    }
  }
}
