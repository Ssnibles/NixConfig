pragma ComponentBehavior: Bound
import Quickshell
import QtQuick
import QtQuick.Layouts
import ".."

// Unified status bar supporting both horizontal top-bar layouts (MangoWC,
// Hyprland) and vertical side-bar layouts (Niri), powered by WmService.
Scope {
  id: root

  readonly property bool isHorizontal: Session.barType !== "niri"
  readonly property bool sideLeft: !root.isHorizontal && Session.barSide !== "right"
  readonly property bool sideRight: !root.isHorizontal && Session.barSide === "right"

  Variants {
    model: Quickshell.screens

    PanelWindow {
      id: barPanel
      required property var modelData
      screen: barPanel.modelData
      visible: UiState.barVisible
      focusable: false
      // Mango's workspace overview only mirrors bottom layer surfaces into
      // each card. On the top layer the bar stayed full screen over the grid.
      // Floating and fullscreen windows cover it here.
      aboveWindows: false

      anchors {
        top: true
        bottom: !root.isHorizontal
        left: root.isHorizontal || root.sideLeft
        right: root.isHorizontal || root.sideRight
      }
      implicitHeight: root.isHorizontal ? Config.barHeight : 0
      implicitWidth: root.isHorizontal ? 0 : Config.barWidth
      exclusionMode: ExclusionMode.Auto
      color: Colours.bg

      // Absorbs every hover and pointer event so the bar never click-throughs
      // to the windows underneath.
      MouseArea {
        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.AllButtons
        onClicked: function(mouse) { mouse.accepted = true }
        onEntered: UiState.lastActiveScreen = barPanel.modelData
      }

      // Thin inner border line separating the bar from workspace windows
      Rectangle {
        anchors.top: root.isHorizontal ? undefined : parent.top
        anchors.bottom: parent.bottom
        anchors.left: (root.isHorizontal || root.sideRight) ? parent.left : undefined
        anchors.right: (root.isHorizontal || root.sideLeft) ? parent.right : undefined
        height: root.isHorizontal ? Config.borderWidth : 0
        width: root.isHorizontal ? 0 : Config.borderWidth
        color: Colours.border
      }

      Item {
        anchors.fill: parent
        // Keep the 1px separator outside the content area so the pill padding
        // stays visually even on the side that touches windows.
        anchors.topMargin: root.isHorizontal ? 0 : Config.barMarginTop
        anchors.bottomMargin: root.isHorizontal ? Config.borderWidth : Config.barMarginBottom
        anchors.leftMargin: root.isHorizontal
          ? Config.barHorizontalMargin
          : Config.barMarginLeft + (root.sideRight ? Config.borderWidth : 0)
        anchors.rightMargin: root.isHorizontal
          ? Config.barHorizontalMargin
          : Config.barMarginRight + (root.sideLeft ? Config.borderWidth : 0)

        // Start section: left on the top bar, top on the side bar.
        GridLayout {
          flow: root.isHorizontal ? GridLayout.LeftToRight : GridLayout.TopToBottom
          rowSpacing: Config.barSpacing
          columnSpacing: Config.barLeftSpacing
          anchors.left: parent.left
          anchors.right: root.isHorizontal ? undefined : parent.right
          anchors.top: root.isHorizontal ? undefined : parent.top
          anchors.verticalCenter: root.isHorizontal ? parent.verticalCenter : undefined

          ClockWidget {
            shown: Config.barShowClock
            horizontal: root.isHorizontal
            sharedWindow: sharedTipWindow
            Layout.alignment: Qt.AlignCenter
          }

          CommandCentreButton {
            shown: Config.barShowCommandCentre
            horizontal: root.isHorizontal
            screen: barPanel.modelData
            sharedWindow: sharedTipWindow
            Layout.alignment: Qt.AlignCenter
          }

          LayoutWidget {
            shown: Config.barShowLayout
            horizontal: root.isHorizontal
            screen: barPanel.modelData
            sharedWindow: sharedTipWindow
            Layout.alignment: Qt.AlignCenter
          }

          WindowTitleWidget {
            shown: Config.barShowWindowTitle
            horizontal: root.isHorizontal
            Layout.alignment: Qt.AlignCenter
          }
        }

        WorkspacesWidget {
          shown: Config.barShowWorkspaces
          anchors.centerIn: parent
          horizontal: root.isHorizontal
          screen: barPanel.modelData
        }

        // End section: right on the top bar, bottom on the side bar.
        GridLayout {
          flow: root.isHorizontal ? GridLayout.LeftToRight : GridLayout.TopToBottom
          rowSpacing: Config.barSpacing
          columnSpacing: Config.barRightSpacing
          anchors.right: parent.right
          anchors.left: root.isHorizontal ? undefined : parent.left
          anchors.bottom: root.isHorizontal ? undefined : parent.bottom
          anchors.verticalCenter: root.isHorizontal ? parent.verticalCenter : undefined

          SystemTrayWidget {
            shown: Config.barShowTray
            horizontal: root.isHorizontal
            sharedWindow: sharedTipWindow
            Layout.alignment: Qt.AlignCenter
          }

          MediaWidget {
            shown: Config.barShowMedia
            horizontal: root.isHorizontal
            sharedWindow: sharedTipWindow
            Layout.alignment: Qt.AlignCenter
          }

          VolumePill {
            shown: Config.barShowVolume
            horizontal: root.isHorizontal
            sharedWindow: sharedTipWindow
            Layout.alignment: Qt.AlignCenter
          }

          NetworkWidget {
            shown: Config.barShowNetwork
            horizontal: root.isHorizontal
            sharedWindow: sharedTipWindow
            Layout.alignment: Qt.AlignCenter
          }

          BatteryWidget {
            shown: Config.barShowBattery
            horizontal: root.isHorizontal
            sharedWindow: sharedTipWindow
            Layout.alignment: Qt.AlignCenter
          }

          LogitechWidget {
            shown: Config.barShowLogitech
            horizontal: root.isHorizontal
            sharedWindow: sharedTipWindow
            Layout.alignment: Qt.AlignCenter
          }
        }
      }

      SharedTooltipWindow {
        id: sharedTipWindow
        screenTarget: barPanel.modelData
        barSide: root.isHorizontal ? "top" : Session.barSide
      }
    }
  }
}
