pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import ".."

// One row in the network and Bluetooth menus. Callers add their trailing detail
// (battery, lock, checkmark) as children, which land in a row on the right.
Rectangle {
  id: root

  property string icon: ""
  property color iconColour: Colours.contentSurfaceVariant
  property string label: ""
  property bool labelBold: false

  default property alias trailing: trailingRow.data

  signal clicked()

  width: parent ? parent.width : 0
  height: Config.space2xl + Config.spaceMd
  radius: Config.itemRadiusSm
  color: hover.containsMouse ? Colours.surfaceContainerHigh : "transparent"

  RowLayout {
    anchors.fill: parent
    anchors.leftMargin: Config.spaceLg
    anchors.rightMargin: Config.spaceLg
    spacing: Config.spaceMd

    Text {
      text: root.icon
      color: root.iconColour
      font.family: Session.monoFont
      font.pixelSize: Config.fontSizeMd
      Layout.alignment: Qt.AlignVCenter
    }

    Text {
      Layout.fillWidth: true
      text: root.label
      color: Colours.contentSurface
      font.family: Session.sansFont
      font.pixelSize: Config.fontSizeMd
      font.bold: root.labelBold
      elide: Text.ElideRight
      Layout.alignment: Qt.AlignVCenter
    }

    Row {
      id: trailingRow
      spacing: Config.spaceSm
      Layout.alignment: Qt.AlignVCenter
    }
  }

  HoverHandler {
    id: hover
  }

  MouseArea {
    anchors.fill: parent
    cursorShape: Qt.PointingHandCursor
    onClicked: root.clicked()
  }
}
