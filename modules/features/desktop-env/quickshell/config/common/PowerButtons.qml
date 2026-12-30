pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import Quickshell
import ".."

// Shared row of system power actions used by the Command Centre and the lock
// screen. Emits `activated` after launching the command so callers can react
// (e.g. hide the Command Centre).
RowLayout {
  id: root

  // The lock screen omits the Lock action (it is already locked).
  property bool showLock: true
  property real buttonRadius: Config.itemRadiusMd
  signal activated()

  spacing: Config.spaceMd

  readonly property var buttonModel: {
    var m = []
    if (root.showLock) {
      m.push({ icon: "󰌾", label: "Lock", cmd: Config.cmdLock, hoverColour: Colours.primary })
    }
    m.push({ icon: "󰤄", label: "Sleep", cmd: Config.cmdSleep, hoverColour: Colours.primary })
    m.push({ icon: "󰜉", label: "Reboot", cmd: Config.cmdReboot, hoverColour: Colours.warning })
    m.push({ icon: "󰐥", label: "Power", cmd: Config.cmdPoweroff, hoverColour: Colours.error })
    return m
  }

  Repeater {
    model: root.buttonModel

    delegate: Rectangle {
      id: buttonDelegate
      required property var modelData
      Layout.fillWidth: true
      Layout.preferredWidth: 1
      height: Config.buttonSizeLg
      radius: root.buttonRadius
      color: hoverArea.containsMouse ? Colours.surfaceContainerHighest : Colours.surfaceContainerHigh
      border.color: hoverArea.containsMouse ? buttonDelegate.modelData.hoverColour : Colours.outlineVariant
      border.width: Config.borderWidth
      scale: hoverArea.pressed ? Config.pressScale : (hoverArea.containsMouse ? Config.hoverScale : 1.0)

      Behavior on scale { NumberAnimation { duration: Config.animFastMs; easing.type: Easing.OutBack } }
      Behavior on color { ColorAnimation { duration: Config.animFastMs } }
      Behavior on border.color { ColorAnimation { duration: Config.animFastMs } }

      MouseArea {
        id: hoverArea
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: {
          Quickshell.execDetached(buttonDelegate.modelData.cmd)
          root.activated()
        }
      }

      Row {
        anchors.centerIn: parent
        spacing: Config.spaceSm

        Text {
          text: buttonDelegate.modelData.icon
          color: hoverArea.containsMouse ? buttonDelegate.modelData.hoverColour : Colours.contentSurface
          font.family: Session.monoFont
          font.pixelSize: Config.iconSizeLg
          anchors.verticalCenter: parent.verticalCenter
        }

        Text {
          text: buttonDelegate.modelData.label
          color: hoverArea.containsMouse ? Colours.contentSurface : Colours.contentSurfaceVariant
          font.family: Session.sansFont
          font.pixelSize: Config.fontSizeMd
          anchors.verticalCenter: parent.verticalCenter
        }
      }
    }
  }
}
