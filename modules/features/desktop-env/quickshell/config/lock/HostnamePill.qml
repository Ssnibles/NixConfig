pragma ComponentBehavior: Bound
import QtQuick
import ".."

// Hostname badge shared by the clustered and split lock screen status layouts.
StatusPill {
  interactive: false
  baseColour: Colours.surfaceContainerHigh
  icon: "󰌾"
  iconColour: Colours.primary
  label: Session.hostname
  labelBold: true
  tooltipEnabled: false
}
