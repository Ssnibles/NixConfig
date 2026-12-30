pragma ComponentBehavior: Bound
import QtQuick
import ".."

// Shared surface card container used by CommandCentre sections, popovers,
// MediaCard, NotificationCard, and LockScreen.
Rectangle {
  id: root

  property color cardColour: Colours.surfaceContainer
  property color borderColour: Colours.outlineVariant
  property real cardRadius: Config.itemRadiusMd

  color: root.cardColour
  radius: root.cardRadius
  border.width: Config.borderWidth
  border.color: root.borderColour
  antialiasing: true

  Behavior on color { ColorAnimation { duration: Config.animNormalMs } }
  Behavior on border.color { ColorAnimation { duration: Config.animNormalMs } }
}
