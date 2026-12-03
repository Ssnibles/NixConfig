pragma ComponentBehavior: Bound
import QtQuick
import ".."

// Battery of the Logitech peripheral with the lowest charge. The tooltip lists
// every connected device; a click opens the OpenLogi app.
StatusPill {
  id: root

  visible: LogitechService.present && root.shown
  icon: LogitechService.icon
  iconColour: LogitechService.colour
  iconSize: root.horizontal ? Config.iconSizeSm : Config.iconSizeLg
  label: LogitechService.label
  labelColour: LogitechService.colour
  labelBold: true
  tooltipTitle: LogitechService.title
  tooltipDetails: LogitechService.details

  onClicked: LogitechService.openApp()

  // The tooltip is the only place the devices are listed, so top the reading up
  // when the pointer arrives instead of polling quickly in the background.
  onHoveredChanged: if (root.hovered) LogitechService.refreshIfStale(30000)
}
