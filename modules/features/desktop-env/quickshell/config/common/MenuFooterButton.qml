pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import ".."

// Wide footer button shared by the status menus, handing off to the full
// network or Bluetooth manager.
Pill {
  id: root

  property string icon: "󰒓"
  property string label: ""

  Layout.fillWidth: true
  pillHeight: Config.buttonSizeMd
  padding: Config.pillPaddingHorizontal
  radius: Config.itemRadiusSm
  baseColour: Colours.surfaceContainerHigh
  hoverColour: Colours.surfaceContainerHighest
  hoverHighlight: true
  border.color: Colours.outlineVariant
  clickable: true

  Row {
    anchors.centerIn: parent
    spacing: Config.spaceSm

    Text {
      text: root.icon
      color: Colours.primary
      font.family: Session.monoFont
      font.pixelSize: Config.iconSizeSm
      anchors.verticalCenter: parent.verticalCenter
    }

    Text {
      text: root.label
      color: Colours.contentSurface
      font.family: Session.sansFont
      font.pixelSize: Config.fontSizeSm
      anchors.verticalCenter: parent.verticalCenter
    }
  }
}
