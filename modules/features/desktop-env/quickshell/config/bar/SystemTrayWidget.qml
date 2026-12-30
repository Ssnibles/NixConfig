pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Widgets
import "../Utils.js" as Utils
import ".."

// System tray widget (StatusNotifierItem / SNI) supporting both horizontal
// top bars and vertical sidebars. Ingests centralised tray state from
// TrayService so multi-monitor bars share a single event-driven model.
Pill {
  id: root

  visible: TrayService.trayHasContent && root.shown
  padding: Config.spaceSm
  implicitWidth: root.horizontal ? (trayLayout.implicitWidth + root.padding * 2) : Config.traySidePillWidth
  implicitHeight: root.horizontal ? Config.pillHeightHorizontal : (trayLayout.implicitHeight + root.padding * 2)

  GridLayout {
    id: trayLayout
    anchors.centerIn: parent
    flow: root.horizontal ? GridLayout.LeftToRight : GridLayout.TopToBottom
    rowSpacing: Config.traySpacing
    columnSpacing: Config.traySpacing

    // Expand/collapse button for hidden tray icons (only shown when UiState.trayShowExpandButton is true)
    Rectangle {
      visible: UiState.trayShowExpandButton && TrayService.trayHiddenCount > 0
      Layout.preferredWidth: Config.iconSizeLg
      Layout.preferredHeight: Config.trayButtonSize
      width: Config.iconSizeLg
      height: Config.trayButtonSize
      radius: Config.itemRadiusXs
      color: UiState.trayExpanded ? Colours.primaryContainer : (toggleMouse.containsMouse ? Colours.surfaceContainerHigh : "transparent")
      Behavior on color { ColorAnimation { duration: Config.animFastMs } }

      Text {
        anchors.centerIn: parent
        text: root.horizontal
          ? (UiState.trayExpanded ? "󰅂" : "󰅁")
          : (UiState.trayExpanded ? "󰅃" : "󰅀")
        color: UiState.trayExpanded ? Colours.contentPrimaryContainer : Colours.contentSurfaceVariant
        font.family: Session.monoFont
        font.pixelSize: Config.fontSizeSm
      }

      MouseArea {
        id: toggleMouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: UiState.trayExpanded = !UiState.trayExpanded
      }
    }

    Repeater {
      model: TrayService.trayVisibleItems

      delegate: Rectangle {
        id: trayDelegate
        required property var modelData

        readonly property string itemId: TrayService.trayItemKey(trayDelegate.modelData)
        readonly property bool isHiddenItem: TrayService.isTrayItemHidden(trayDelegate.modelData)
        readonly property string appTitle: {
          if (!trayDelegate.modelData) return "Application"
          return trayDelegate.modelData.tooltipTitle
            || trayDelegate.modelData.title
            || Utils.prettifyAppName(trayDelegate.modelData.id)
            || "Application"
        }
        // True while this tile's menu is the card the layer renders.
        readonly property bool menuActive: trayTip.shown

        Layout.preferredWidth: Config.trayButtonSize
        Layout.preferredHeight: Config.trayButtonSize
        width: Config.trayButtonSize
        height: Config.trayButtonSize
        radius: Config.itemRadiusXs
        opacity: trayDelegate.isHiddenItem ? 0.55 : 1.0
        color: (trayTip.hovered || trayDelegate.menuActive)
          ? Colours.surfaceContainerHigh
          : "transparent"
        Behavior on color { ColorAnimation { duration: Config.animFastMs } }

        property var _focusTargets: []

        // Raises the app if it has a window and asks the item to open one if it
        // has none. Calling activate() first would hide the window of items
        // whose Activate toggles an already visible window. The menu passes
        // invoke false because its Focus Application pill must not toggle.
        function focusApp(invoke) {
          if (!trayDelegate.modelData) return
          var item = trayDelegate.modelData
          trayDelegate._focusTargets = Utils.goToSource(item, false)
          WindowFocuser.focus(trayDelegate._focusTargets, function() {
            if (invoke === false) return
            try {
              if (!item.onlyMenu && typeof item.activate === "function") item.activate()
            } catch (e) {}
            focusFollowUpTimer.restart()
          })
        }

        Timer {
          id: focusFollowUpTimer
          interval: 180
          repeat: false
          onTriggered: {
            if (trayDelegate._focusTargets && trayDelegate._focusTargets.length > 0) {
              WindowFocuser.focus(trayDelegate._focusTargets)
            }
          }
        }

        Tooltip {
          id: trayTip
          target: trayDelegate
          contentWidth: Config.trayMenuWidth
          contentComponent: Component {
            TrayMenu {
              trayTarget: trayDelegate
            }
          }
        }

        IconImage {
          anchors.centerIn: parent
          implicitSize: Config.trayIconSize
          source: trayDelegate.modelData ? trayDelegate.modelData.icon : ""
        }

        MouseArea {
          anchors.fill: parent
          cursorShape: Qt.PointingHandCursor
          acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton

          onClicked: function(mouse) {
            if (!trayDelegate.modelData) return
            if (mouse.button === Qt.LeftButton) {
              if (Config.trayLeftClickAction === "menu") {
                trayTip.openNow()
              } else if (Config.trayLeftClickAction === "activate") {
                trayDelegate.modelData.activate()
              } else {
                trayDelegate.focusApp()
              }
            } else if (mouse.button === Qt.RightButton) {
              trayTip.openNow()
            } else if (mouse.button === Qt.MiddleButton) {
              trayDelegate.modelData.secondaryActivate()
            }
          }

          onWheel: function(wheel) {
            if (trayDelegate.modelData) {
              trayDelegate.modelData.scroll(wheel.angleDelta.y, false)
              wheel.accepted = true
            }
          }
        }
      }
    }
  }
}
