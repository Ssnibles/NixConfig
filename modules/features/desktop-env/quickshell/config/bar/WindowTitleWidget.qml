pragma ComponentBehavior: Bound
import QtQuick
import ".."

Item {
  id: root

  property string titleText: WmService.currentTitle
  property string uiFont: Session.monoFont
  property color textColour: Colours.contentSurface
  property int fontSize: Config.fontSizeMd
  property real targetRotation: horizontal ? 0 : 270
  property bool horizontal: false
  property int maxText: horizontal ? Config.windowTitleMaxWidthHorizontal : Config.windowTitleMaxWidthVertical
  property bool italic: true
  property bool shown: true
  property int horizontalPadding: Config.pillPaddingHorizontal + Config.space2xs

  readonly property real textExtent: Math.min(titleLabel.implicitWidth, root.maxText)
  // Only worth a tooltip when part of the title is hidden. The side bar does
  // not elide, it clips, so both layouts compare against the same limit.
  readonly property bool truncated: root.titleText !== "" && titleLabel.implicitWidth > root.maxText

  implicitWidth: horizontal ? (root.textExtent + root.horizontalPadding * 2) : (Config.pillHeightHorizontal + Config.space2xs)
  implicitHeight: horizontal ? Config.pillHeightHorizontal : root.textExtent
  width: implicitWidth
  height: implicitHeight
  visible: root.titleText !== "" && root.shown
  clip: true

  Behavior on width {
    enabled: root.horizontal
    NumberAnimation { duration: Config.animSmoothMs; easing.type: Easing.OutCubic }
  }

  // Horizontal pill background (used in top bar mode)
  Rectangle {
    visible: root.horizontal
    anchors.fill: parent
    radius: height / 2
    color: Colours.surfaceContainerLow
    border.width: Config.borderWidth
    border.color: Colours.outlineVariant
    antialiasing: true
  }

  Text {
    id: titleLabel
    text: root.titleText
    color: root.textColour
    font.family: root.uiFont
    font.pixelSize: root.fontSize
    font.italic: root.italic
    elide: root.horizontal ? Text.ElideRight : Text.ElideNone
    verticalAlignment: Text.AlignVCenter

    anchors.centerIn: root.horizontal ? parent : undefined

    transform: [
      Rotation {
        angle: root.horizontal ? 0 : root.targetRotation
        origin.x: 0
        origin.y: 0
      },
      Translate {
        x: 0
        y: root.horizontal ? 0 : titleLabel.implicitWidth
      }
    ]

    width: root.horizontal ? root.textExtent : titleLabel.implicitWidth
    height: root.horizontal ? parent.height : (Config.pillHeightHorizontal + Config.space2xs)
  }

  // Long titles are clipped in the bar, so hovering reveals the whole thing.
  // Short ones have nothing to add, hence the truncation gate.
  Tooltip {
    target: root
    enabled: root.truncated
    title: root.titleText
    maxWidth: Config.windowTitleTooltipMaxWidth
  }
}
