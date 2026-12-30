pragma ComponentBehavior: Bound
import QtQuick
import ".."

// Centred icon and label for a list or panel with nothing to show. The icon is
// optional, so a plain message still lines up with the same size and colour.
Row {
  id: root

  property string icon: ""
  property string label: ""

  spacing: Config.spaceMd

  Text {
    visible: root.icon !== ""
    text: root.icon
    color: Colours.outline
    font.family: Session.monoFont
    font.pixelSize: Config.iconSizeXl
    anchors.verticalCenter: parent.verticalCenter
  }

  Text {
    text: root.label
    color: Colours.contentSurfaceVariant
    font.family: Session.sansFont
    font.pixelSize: Config.fontSizeMd
    anchors.verticalCenter: parent.verticalCenter
  }
}
