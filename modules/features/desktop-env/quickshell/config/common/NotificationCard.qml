pragma ComponentBehavior: Bound
import QtQuick
import ".."

// Single notification card rendered by NotificationOverlay (live toasts) and
// CommandCentre (notification history). Consumes normalised items produced by
// NotificationService directly via `model`.
Card {
  id: root

  required property var model
  required property int index
  property bool isHistory: false
  // Toasts pop in once on creation; history cards skip the animation.
  property bool animateEntry: false
  property real entryScale: 1.0

  readonly property int uid: model.uid !== undefined ? model.uid : -1
  readonly property bool isMedia: Boolean(model.isMedia)
  readonly property int urgency: model.urgency !== undefined ? model.urgency : 1
  readonly property string primaryIcon: model.primaryIcon || ""
  readonly property string fallbackIcon: model.fallbackIcon || ""
  readonly property string glyph: model.glyph || Config.notifDefaultFallbackGlyph || "󰂚"
  readonly property var actions: (Config.notifShowActions && model.hasActions)
    ? NotificationService.actionsFor(root.uid)
    : []

  property bool primaryFailed: false
  property bool fallbackFailed: false
  onPrimaryIconChanged: primaryFailed = false
  onFallbackIconChanged: fallbackFailed = false

  readonly property string iconSource: (!primaryFailed && primaryIcon !== "")
    ? primaryIcon
    : ((!fallbackFailed && fallbackIcon !== "") ? fallbackIcon : "")

  HoverHandler { id: cardHover }
  readonly property bool isHovered: cardHover.hovered
  onIsHoveredChanged: {
    if (!root.isHistory) NotificationService.setHovered(root.uid, root.isHovered)
  }
  Component.onDestruction: {
    if (!root.isHistory && root.uid >= 0) NotificationService.setHovered(root.uid, false)
  }

  readonly property int targetIconSize: isMedia ? Config.notifMediaIconSize : Config.notifIconSize
  readonly property int targetIconRadius: Config.notifIconRadius

  readonly property color detailColour: urgency === 2 ? Colours.contentErrorContainer : (isMedia ? Colours.contentSecondaryContainer : Colours.contentSurfaceVariant)
  readonly property color bodyColour: urgency === 2 ? Colours.contentErrorContainer : (isMedia ? Colours.contentSecondaryContainer : Colours.contentSurface)
  readonly property color titleColour: urgency === 2 ? Colours.contentErrorContainer : (isMedia ? Colours.contentSecondaryContainer : Colours.primary)
  readonly property color accentColour: urgency === 2 ? Colours.error : (isMedia ? Colours.secondary : Colours.primary)

  width: parent ? parent.width : Config.notifWidth
  height: Math.max(contentCol.implicitHeight, targetIconSize) + Config.notifCardMargins * 2
  cardRadius: Config.notifRadius
  cardColour: urgency === 2 ? Colours.errorContainer : (isMedia ? Colours.secondaryContainer : (isHovered ? Colours.surfaceContainerHighest : Colours.surfaceContainerHigh))
  borderColour: root.isHovered ? accentColour : (urgency === 2 ? Colours.error : (isMedia ? Colours.secondary : Colours.outlineVariant))

  scale: root.isHovered ? (hoverArea.pressed ? 0.98 : Config.notifHoverScale) : 1.0

  Behavior on scale { NumberAnimation { duration: Config.animFastMs } }

  // Kept separate from `scale` so the entry animation cannot fight the hover
  // binding. A Transition that animated `scale` directly left cards stuck at a
  // partial size until the next hover reasserted the binding.
  transform: Scale {
    origin.x: root.width / 2
    origin.y: root.height / 2
    xScale: root.entryScale
    yScale: root.entryScale
  }

  Component.onCompleted: {
    if (root.animateEntry) entryAnimation.start()
  }

  NumberAnimation {
    id: entryAnimation
    target: root
    property: "entryScale"
    from: 0.8
    to: 1.0
    duration: Config.notifAnimMs
    easing.type: Easing.OutBack
  }

  MouseArea {
    id: hoverArea
    anchors.fill: parent
    acceptedButtons: Qt.LeftButton | Qt.RightButton
    cursorShape: Qt.PointingHandCursor
    onClicked: function(mouse) {
      if (mouse.button === Qt.RightButton || Config.notifLeftClickAction === "focus") {
        NotificationService.activate(root.uid, root.isHistory)
      } else {
        NotificationService.dismiss(root.uid, root.isHistory)
      }
    }
  }

  // Left-side Icon / Avatar Container
  Item {
    id: iconContainer
    anchors.left: parent.left
    anchors.leftMargin: Config.notifCardMargins
    anchors.top: parent.top
    anchors.topMargin: Config.notifCardMargins
    width: root.targetIconSize
    height: root.targetIconSize

    Rectangle {
      anchors.fill: parent
      radius: root.targetIconRadius
      color: urgency === 2 ? Colours.error : (isMedia ? Colours.secondary : Colours.primaryContainer)
      border.color: Colours.outlineVariant
      border.width: Config.borderWidth

      Text {
        anchors.centerIn: parent
        text: root.glyph
        color: root.urgency === 2 ? Colours.contentError : (root.isMedia ? Colours.contentSecondary : Colours.contentPrimaryContainer)
        font.pixelSize: (root.glyph.length === 1) ? Config.iconSizeLg : Config.iconSizeXl
        font.bold: root.glyph.length === 1
        font.family: (root.glyph.length === 1) ? Session.sansFont : Session.monoFont
        visible: !iconImage.ready
      }

      RoundedImage {
        id: iconImage
        anchors.fill: parent
        sourceSize: Qt.size(root.targetIconSize * 2, root.targetIconSize * 2)
        radius: root.targetIconRadius
        source: root.iconSource
        onSourceError: {
          if (!root.primaryFailed && root.primaryIcon !== "") {
            root.primaryFailed = true
          } else {
            root.fallbackFailed = true
          }
        }
      }

      MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        cursorShape: Qt.PointingHandCursor
        onClicked: NotificationService.activate(root.uid, root.isHistory)
      }
    }
  }

  // Text & Actions Column
  Column {
    id: contentCol
    anchors.left: iconContainer.right
    anchors.leftMargin: Config.spaceMd
    anchors.right: parent.right
    anchors.rightMargin: Config.notifCardMargins
    anchors.top: parent.top
    anchors.topMargin: Config.notifCardMargins
    spacing: Config.spaceSm

    // Header Row: Title + Timestamp
    Row {
      width: parent.width
      spacing: Config.spaceSm

      Text {
        width: timeLabel.visible ? (parent.width - timeLabel.implicitWidth - Config.spaceSm) : parent.width
        text: root.model.title || ""
        color: root.titleColour
        font.bold: true
        font.pixelSize: Config.fontSizeMd
        font.family: Session.sansFont
        elide: Text.ElideRight
      }

      Text {
        id: timeLabel
        text: root.model.timeStr || ""
        color: root.detailColour
        font.pixelSize: Config.fontSizeXs
        font.family: Session.sansFont
        visible: text !== ""
      }
    }

    // Body / Track Title. Links handle their own clicks; card hover stays on
    // the root HoverHandler so the text cannot block it.
    Text {
      width: parent.width
      text: root.model.body || ""
      textFormat: Text.StyledText
      linkColor: root.urgency === 2 ? Colours.contentErrorContainer : Colours.primary
      color: root.bodyColour
      font.pixelSize: Config.fontSizeMd
      font.family: Session.sansFont
      maximumLineCount: root.isMedia ? 1 : Config.notifMaxLines
      elide: Text.ElideRight
      wrapMode: root.isMedia ? Text.NoWrap : Text.Wrap
      visible: text !== ""
      onLinkActivated: function(link) { NotificationService.openLink(link) }
    }

    // Subtext / Media Artist
    Text {
      width: parent.width
      text: root.model.subtext || ""
      color: root.detailColour
      font.pixelSize: Config.fontSizeSm
      font.family: Session.sansFont
      elide: Text.ElideRight
      visible: text !== ""
    }

    // Action Buttons Row
    Row {
      spacing: Config.spaceSm
      visible: root.actions.length > 0

      Repeater {
        model: root.actions
        delegate: Pill {
          id: actionBtn
          required property var modelData
          pillHeight: Config.pillHeightHorizontal
          radius: Config.itemRadiusSm
          padding: Config.pillPaddingHorizontal
          baseColour: Colours.surfaceContainerHigh
          hoverColour: Colours.surfaceContainerHighest
          hoverHighlight: true
          border.color: actionBtn.hovered ? Colours.primary : Colours.outlineVariant
          clickable: true
          onClicked: NotificationService.invokeAction(root.uid, actionBtn.modelData, root.isHistory)

          Text {
            anchors.centerIn: parent
            text: actionBtn.modelData.text || actionBtn.modelData.identifier
            font.pixelSize: Config.fontSizeXs
            font.bold: true
            font.family: Session.sansFont
            color: actionBtn.hovered ? Colours.primary : Colours.contentSurfaceVariant
          }
        }
      }
    }
  }
}
