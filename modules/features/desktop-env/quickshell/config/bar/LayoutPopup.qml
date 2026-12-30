pragma ComponentBehavior: Bound
import QtQuick
import ".."

// Tiling layout selector shown in the bar layout widget popup.
Card {
  id: root

  property string currentSymbol: ""

  // Normalised through the compositor backend so "[1]", "[M]", and "monocle"
  // all resolve to the same entry.
  readonly property string currentName: WmService.getLayoutInfo(root.currentSymbol).symbol

  width: Config.space2xl * 5
  height: contentCol.implicitHeight + Config.popupContentMargins * 2
  cardRadius: Config.popupRadius
  cardColour: Colours.surfaceContainerLow
  borderColour: Colours.outline

  Column {
    id: contentCol
    anchors.left: parent.left
    anchors.right: parent.right
    anchors.top: parent.top
    anchors.margins: Config.popupContentMargins
    spacing: Config.popupContentSpacing

    Repeater {
      model: WmService.availableLayouts

      delegate: Rectangle {
        id: layoutOption
        required property var modelData
        readonly property bool isCurrent: layoutOption.modelData.symbol === root.currentName

        width: contentCol.width
        height: Config.buttonSizeMd
        radius: Config.itemRadiusSm
        color: layoutOption.isCurrent
          ? Colours.primaryContainer
          : (rowMouse.containsMouse ? Colours.surfaceContainerHigh : "transparent")

        Behavior on color { ColorAnimation { duration: Config.animFastMs } }

        Item {
          anchors.fill: parent
          anchors.leftMargin: Config.spaceMd
          anchors.rightMargin: Config.spaceMd

          Row {
            anchors.left: parent.left
            anchors.verticalCenter: parent.verticalCenter
            spacing: Config.spaceSm

            Text {
              text: layoutOption.modelData.icon
              color: layoutOption.isCurrent ? Colours.contentPrimaryContainer : Colours.primary
              font.family: Session.monoFont
              font.pixelSize: Config.iconSizeSm
              anchors.verticalCenter: parent.verticalCenter
            }

            Text {
              text: layoutOption.modelData.name
              color: layoutOption.isCurrent ? Colours.contentPrimaryContainer : Colours.contentSurface
              font.family: Session.sansFont
              font.pixelSize: Config.fontSizeSm
              font.bold: layoutOption.isCurrent
              anchors.verticalCenter: parent.verticalCenter
            }
          }

          Text {
            text: layoutOption.modelData.key ? ("Super+" + layoutOption.modelData.key) : ""
            visible: layoutOption.modelData.key !== ""
            color: layoutOption.isCurrent ? Colours.contentPrimaryContainer : Colours.contentSurfaceVariant
            font.family: Session.monoFont
            font.pixelSize: Config.fontSizeXs
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
          }
        }

        MouseArea {
          id: rowMouse
          anchors.fill: parent
          hoverEnabled: true
          cursorShape: Qt.PointingHandCursor
          onClicked: WmService.setLayout(layoutOption.modelData.symbol)
        }
      }
    }
  }
}
