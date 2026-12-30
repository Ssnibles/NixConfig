pragma ComponentBehavior: Bound
import QtQuick
import ".."

// Default tooltip card: an optional icon and title header, then one wrapped
// line per detail. SharedTooltipWindow sizes the card from the tooltip's
// declared width, so long text wraps instead of resizing the popup.
Card {
  id: root

  property var tooltip: null

  readonly property string iconText: root.tooltip ? root.tooltip.icon : ""
  readonly property string titleText: root.tooltip ? root.tooltip.title : ""
  // Empty entries would otherwise leave blank rows behind.
  readonly property var detailLines: {
    var source = (root.tooltip && root.tooltip.details) ? root.tooltip.details : []
    var lines = []
    for (var i = 0; i < source.length; i++) {
      if (source[i] === undefined || source[i] === null) continue
      var text = String(source[i]).trim()
      if (text !== "") lines.push(text)
    }
    return lines
  }

  readonly property int textMax: Math.max(0, root.width - Config.popupContentMargins * 2)
  readonly property int iconExtent: root.iconText === ""
    ? 0
    : Math.ceil(iconLabel.implicitWidth) + Config.spaceSm

  width: parent ? parent.width : 0
  height: content.implicitHeight + Config.popupContentMargins * 2
  cardRadius: Config.popupRadius
  cardColour: Colours.surfaceContainerLow
  borderColour: Colours.outline

  Column {
    id: content
    anchors.left: parent.left
    anchors.right: parent.right
    anchors.top: parent.top
    anchors.margins: Config.popupContentMargins
    spacing: Config.popupContentSpacing

    Row {
      // Hidden rows are skipped by the Column, spacing included.
      visible: root.iconText !== "" || root.titleText !== ""
      spacing: Config.spaceSm

      Text {
        id: iconLabel
        visible: root.iconText !== ""
        text: root.iconText
        color: Colours.primary
        font.family: Session.monoFont
        font.pixelSize: Config.iconSizeLg
        anchors.verticalCenter: parent.verticalCenter
      }

      Text {
        visible: root.titleText !== ""
        // Wraps inside the card rather than eliding, so a long window title
        // stays readable.
        width: Math.max(0, root.textMax - root.iconExtent)
        text: root.titleText
        color: Colours.contentSurface
        font.family: Session.sansFont
        font.pixelSize: Config.fontSizeLg
        font.bold: true
        wrapMode: Text.WrapAtWordBoundaryOrAnywhere
        anchors.verticalCenter: parent.verticalCenter
      }
    }

    Divider {
      width: parent.width
      visible: root.detailLines.length > 0 && (root.iconText !== "" || root.titleText !== "")
    }

    Repeater {
      model: root.detailLines

      delegate: Text {
        required property var modelData
        width: root.textMax
        text: modelData
        color: Colours.contentSurfaceVariant
        font.family: Session.sansFont
        font.pixelSize: Config.fontSizeMd
        wrapMode: Text.WrapAtWordBoundaryOrAnywhere
      }
    }
  }
}
