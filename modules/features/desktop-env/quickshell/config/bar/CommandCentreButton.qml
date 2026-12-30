pragma ComponentBehavior: Bound
import Quickshell
import QtQuick
import ".."

Pill {
  id: root

  property var screen: null

  padding: Config.spaceXs
  clickable: true
  pillColour: UiState.commandCentreVisible ? Colours.primaryContainer : (root.hovered ? Colours.surfaceContainerHigh : Colours.surfaceContainerLow)
  borderColour: UiState.commandCentreVisible ? Colours.primary : (root.hovered ? Colours.outline : Colours.outlineVariant)

  onClicked: {
    if (UiState.commandCentreVisible) {
      UiState.commandCentreVisible = false
    } else {
      if (root.screen) {
        UiState.targetScreen = root.screen
        UiState.lastActiveScreen = root.screen
      }
      UiState.commandCentreVisible = true
    }
  }

  Text {
    text: "󰘳" // Dashboard/Control Centre icon
    color: UiState.commandCentreVisible ? Colours.contentPrimaryContainer : (root.hovered ? Colours.primary : Colours.contentSurfaceVariant)
    font.family: Session.monoFont
    font.pixelSize: Config.iconSizeMd
    anchors.centerIn: parent
  }

  Tooltip {
    target: root
    icon: "󰘳"
    iconColour: Colours.primary
    title: "Command Centre"
    details: [UiState.commandCentreVisible ? "Left click · Close" : "Left click · Open"]
  }
}
