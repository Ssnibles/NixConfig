pragma ComponentBehavior: Bound
import Quickshell
import Quickshell.Wayland
import QtQuick
import ".."

// Centred network and Bluetooth menus, opened from the status pills. The card
// takes keyboard focus so the Wi-Fi password field works, and Escape or a click
// outside closes it.
//
// The panel outlives UiState.statusMenu by one fade so it can close smoothly,
// which means the menu it was showing has to be remembered locally.
Scope {
  id: root

  property bool closing: false
  // Kept true from open until the exit animation ends, so the panel is not
  // rebuilt when `closing` toggles while it is already on screen.
  property bool panelOpen: false
  property string shownMenu: ""

  // The bar and Command Centre both track the cursor's screen, so this stays
  // stable while the menu is open.
  readonly property var screen: UiState.lastActiveScreen
    || (Quickshell.screens.length > 0 ? Quickshell.screens[0] : null)

  Connections {
    target: UiState
    function onStatusMenuChanged() {
      if (UiState.statusMenu !== "") {
        root.shownMenu = UiState.statusMenu
        root.panelOpen = true
        root.closing = false
      } else if (root.shownMenu !== "") {
        root.closing = true
      }
    }
  }

  Variants {
    model: root.panelOpen && root.screen ? [root.screen] : []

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
      WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand
      exclusionMode: ExclusionMode.Ignore
      visible: true

      property real panelOpacity: 0
      property real panelSlide: -Config.overlaySlideOffset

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
        NumberAnimation { target: panel; property: "panelSlide"; to: -Config.overlaySlideOffset; duration: Config.overlayCloseMs; easing.type: Easing.OutCubic }
        onFinished: {
          // A menu reopened mid-fade must stay up with its new content.
          if (!root.closing) return
          root.shownMenu = ""
          root.panelOpen = false
          root.closing = false
          Qt.callLater(gc)
        }
      }

      MouseArea {
        anchors.fill: parent
        onClicked: UiState.closeStatusMenu()
      }

      Card {
        id: menuCard
        anchors.centerIn: parent
        width: Config.statusMenuWidth
        height: Config.statusMenuHeight
        cardColour: Colours.surfaceContainerLow
        borderColour: Colours.outline
        cardRadius: Config.commandCentreRadius
        opacity: panel.panelOpacity
        transform: Translate { y: panel.panelSlide }
        focus: true

        Component.onCompleted: forceActiveFocus()

        Keys.onPressed: function(event) {
          if (event.key === Qt.Key_Escape) {
            UiState.closeStatusMenu()
            event.accepted = true
          }
        }

        MouseArea {
          anchors.fill: parent
          onClicked: function(mouse) { mouse.accepted = true }
        }

        Loader {
          anchors.fill: parent
          sourceComponent: root.shownMenu === "network" ? networkMenuComponent : bluetoothMenuComponent
        }
      }
    }
  }

  Component {
    id: networkMenuComponent

    NetworkMenu { }
  }

  Component {
    id: bluetoothMenuComponent

    BluetoothMenu { }
  }
}
