pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import ".."

// One layer window per display that renders the tooltip card. It owns the fade
// and grace timing, screen-edge clamping, and instant swapping between adjacent
// widgets.
//
// The window is a column of fixed width hugging the bar, spanning the screen on
// the other axis, and the card sits inside it. Sizing the window from the card
// instead would make every open and every swap a layer surface resize, and the
// compositor keeps showing the old buffer until the new size arrives, so the
// popup jumps. The card's own size is only ever an item-level change.
PanelWindow {
  id: root

  property var screenTarget: null
  screen: screenTarget

  property string barSide: "left" // "left" | "right" | "top"

  // Subtree whose tooltips this layer renders. bar.qml points it at the bar
  // content root, which every bar widget descends from.
  property Item ownerScope: null
  property Item _registeredScope: null

  // Distance from the anchored screen edge. A negative value keeps the default
  // bar gap; set it to park the tooltip next to something that is not a bar
  // (e.g. just outside the command centre card).
  property int edgeOffset: -1
  readonly property int edgeDistance: root.edgeOffset >= 0
    ? root.edgeOffset
    : (root.barSide === "top" ? Config.barHeight + Config.spaceSm : Config.popupGap)

  // Tooltip under the cursor, and the one still on screen while it fades out.
  property var activeTip: null
  property var shownTip: null
  property bool recentlyActive: false
  property bool leaving: false

  // Custom cards can declare `ready` to hold the fade until their content has
  // loaded, so a D-Bus menu appears whole instead of filling in after it opens.
  // The timeout covers content that never reports ready.
  readonly property bool contentReady: {
    var item = tipLoader.item
    return item === null || item.ready === undefined || item.ready
  }
  property bool settleTimedOut: false
  readonly property bool cardSettled: root.contentReady || root.settleTimedOut
  property real cardOpacity: 0

  readonly property bool isOpen: root.shownTip !== null
  readonly property bool hovered: tipLoader.item !== null && cardHover.hovered
  // Plain label tooltips let pointer events through to the window below; only
  // cards that hold controls claim the pointer.
  readonly property bool tipInteractive: root.shownTip ? root.shownTip.interactive : false

  readonly property int screenW: root.screenTarget ? root.screenTarget.width : 1920
  readonly property int screenH: root.screenTarget ? root.screenTarget.height : 1080

  // Column geometry reads only the bar side and the screen, so a card that
  // changes size never touches the surface.
  property int columnWidth: Config.popupLayerWidth
  readonly property int columnTop: root.barSide === "top" ? root.edgeDistance : Config.spaceSm
  readonly property int columnHeight: Math.max(0, root.screenH - root.columnTop - Config.spaceSm)

  // A side bar pins the column and lets the card follow the pointer vertically.
  // A top bar slides the whole column along the edge, since the card is flush
  // with the bar.
  readonly property int columnStart: {
    if (root.barSide !== "top") return 0
    return Math.round(Math.max(Config.spaceLg,
      Math.min(root.targetPoint.x - root.columnWidth / 2, root.screenW - root.columnWidth - Config.spaceLg)))
  }

  // Sum of every ancestor offset. Reading it inside targetPoint makes that
  // binding depend on each layout position, which mapToItem alone does not
  // report, so the card follows the target when the bar reflows.
  function _anchorOffset(item) {
    var offset = 0
    for (var node = item; node; node = node.parent) offset += node.x + node.y
    return offset
  }

  function _declaredWidth(tip) {
    if (!tip) return 0
    return tip.contentWidth > 0 ? tip.contentWidth : tip.maxWidth
  }

  // Centre of the target in scene coordinates.
  readonly property point targetPoint: {
    var tip = root.shownTip
    if (!tip || !tip.target) return Qt.point(0, 0)
    root._anchorOffset(tip.target)
    var p = tip.target.mapToItem(null, tip.target.width / 2, tip.target.height / 2)
    return p ? p : Qt.point(0, 0)
  }

  // Width comes from the tooltip's own settings, never from the card, so a
  // swap never needs a measuring pass.
  readonly property int cardW: Math.min(root._declaredWidth(root.shownTip), root.columnWidth)
  readonly property int cardH: (tipLoader.item && tipLoader.item.height > 0)
    ? Math.ceil(tipLoader.item.height)
    : 0

  // The card keeps the gap to the bar, then centres on the target as far as the
  // column and the screen edges allow.
  readonly property int cardX: {
    if (root.barSide === "left") return 0
    if (root.barSide === "right") return Math.max(0, root.columnWidth - root.cardW)
    return Math.round(Math.max(0, Math.min(
      root.targetPoint.x - root.columnStart - root.cardW / 2,
      root.columnWidth - root.cardW)))
  }
  readonly property int cardY: {
    if (root.barSide === "top") return 0
    return Math.round(Math.max(0, Math.min(
      root.targetPoint.y - root.columnTop - root.cardH / 2,
      root.columnHeight - root.cardH)))
  }

  // Opacity is driven here rather than by a Behaviour: a card that swaps in
  // while its content is still loading has to vanish at once, but opening and
  // closing fade.
  NumberAnimation {
    id: opacityAnim
    target: root
    property: "cardOpacity"
    duration: Config.popupFadeMs
    easing.type: Easing.OutQuad
  }

  // Entrance slide: the card starts tucked against the bar and settles into
  // place, so a swap reads as a new card arriving instead of content changing
  // in place under a card that jumped across the screen.
  property real revealProgress: 1
  readonly property real shiftX: root.barSide === "top"
    ? 0
    : (root.barSide === "left" ? -1 : 1) * Config.popupSlideOffset * (1 - root.revealProgress)
  readonly property real shiftY: root.barSide === "top"
    ? -Config.popupSlideOffset * (1 - root.revealProgress)
    : 0

  NumberAnimation {
    id: revealAnim
    target: root
    property: "revealProgress"
    from: 0
    to: 1
    duration: Config.popupFadeMs
    easing.type: Easing.OutCubic
  }

  function _revealCard() {
    // Start from nothing so the incoming content fades in rather than being
    // replaced in place at full opacity.
    opacityAnim.stop()
    root.cardOpacity = 0
    revealAnim.stop()
    root.revealProgress = 0
    revealAnim.start()
    root._updateOpacity(true)
  }

  function _updateOpacity(animate) {
    var target = (root.shownTip !== null && root.cardSettled && !root.leaving) ? 1 : 0
    if (target === root.cardOpacity) return
    if (animate) {
      opacityAnim.stop()
      opacityAnim.to = target
      opacityAnim.start()
    } else {
      opacityAnim.stop()
      root.cardOpacity = target
    }
  }

  onActiveTipChanged: {
    if (activeTip !== null) {
      graceFadeTimer.stop()
      recentTimer.stop()
      fadeTimer.stop()
      // Grow the column only while no surface exists. Resizing a mapped layer
      // keeps the old buffer on screen until the new size arrives.
      if (root.shownTip === null) {
        root.columnWidth = Math.max(Config.popupLayerWidth, root._declaredWidth(activeTip))
      }
      shownTip = activeTip
      recentlyActive = true
      leaving = false
      root._revealCard()
    } else if (!root.hovered) {
      recentTimer.restart()
      fadeTimer.stop()
      graceFadeTimer.restart()
    }
  }

  // A card that is still loading takes no space on screen, so a menu that has
  // not arrived yet never shows in front of the one it replaces. It gets the
  // entrance once it is ready.
  onCardSettledChanged: {
    if (root.cardSettled) root._revealCard()
    else root._updateOpacity(false)
  }

  // Every surface starts from the configured width, and only the card that is
  // open can widen it.
  onShownTipChanged: {
    if (root.shownTip === null) {
      settleTimer.stop()
      root.settleTimedOut = false
      root.leaving = false
      root.columnWidth = Config.popupLayerWidth
      root._updateOpacity(false)
      return
    }
    root.settleTimedOut = false
    settleTimer.restart()
  }

  onHoveredChanged: {
    if (hovered) {
      graceFadeTimer.stop()
      fadeTimer.stop()
      leaving = false
      root._updateOpacity(true)
    } else if (root.activeTip === null) {
      graceFadeTimer.restart()
    }
  }

  onLeavingChanged: root._updateOpacity(true)

  // The grace window lets the cursor cross the gap to the card without the
  // tooltip flickering closed; the fade timer then releases the card.
  Timer {
    id: graceFadeTimer
    interval: Config.popupGraceMs
    onTriggered: {
      if (root.activeTip === null && !root.hovered) {
        root.leaving = true
        fadeTimer.restart()
      }
    }
  }

  Timer {
    id: settleTimer
    interval: Config.popupSettleMs
    onTriggered: root.settleTimedOut = true
  }

  Timer {
    id: recentTimer
    interval: Config.popupGraceMs
    onTriggered: root.recentlyActive = false
  }

  Timer {
    id: fadeTimer
    interval: Config.popupFadeMs
    onTriggered: {
      root.shownTip = null
      Qt.callLater(gc)
    }
  }

  // Hiding the bar with a tooltip open would otherwise leave the card afloat.
  Connections {
    target: UiState
    function onBarVisibleChanged() {
      if (!UiState.barVisible) root.closeNow()
    }
  }

  Component.onDestruction: TooltipHost.detach(root._registeredScope)

  // Re-registers when the scope changes so the registry never points at a
  // subtree this layer does not serve.
  onOwnerScopeChanged: {
    TooltipHost.detach(root._registeredScope)
    root._registeredScope = root.ownerScope
    TooltipHost.attach(root._registeredScope, root)
  }

  visible: root.isOpen && UiState.barVisible
  focusable: false
  aboveWindows: true
  exclusionMode: ExclusionMode.Ignore
  color: "transparent"

  // A null item leaves the input region empty, so a plain tooltip never
  // intercepts a click. The mask follows the card inside the column, and a card
  // still waiting on content takes no input because it is invisible.
  mask: Region { item: (root.tipInteractive && root.cardSettled) ? tipLoader.item : null }

  function openNow(tooltip) {
    graceFadeTimer.stop()
    recentTimer.stop()
    fadeTimer.stop()
    root.activeTip = tooltip
    root.shownTip = tooltip
    root.recentlyActive = true
    root.leaving = false
  }

  function closeNow() {
    graceFadeTimer.stop()
    recentTimer.stop()
    fadeTimer.stop()
    root.activeTip = null
    root.leaving = false
    root.shownTip = null
    root.recentlyActive = false
    Qt.callLater(gc)
  }

  // Anchored to the bar edge on one axis and stretched over the screen on the
  // other, so the surface size is a constant.
  anchors {
    top: true
    bottom: true
    left: root.barSide !== "right"
    right: root.barSide === "right"
  }

  margins {
    top: root.columnTop
    bottom: Config.spaceSm
    left: root.barSide === "top"
      ? root.columnStart
      : (root.barSide === "left" ? root.edgeDistance : 0)
    right: root.barSide === "right" ? root.edgeDistance : 0
  }

  implicitWidth: root.columnWidth
  // The compositor fills the height between the top and bottom margins.
  implicitHeight: 0

  Loader {
    id: tipLoader
    x: root.cardX + root.shiftX
    y: root.cardY + root.shiftY
    width: root.cardW
    opacity: root.cardOpacity

    readonly property var src: root.shownTip

    sourceComponent: src ? (src.contentComponent ? src.contentComponent : defaultCard) : null

    HoverHandler {
      id: cardHover
    }

    Component {
      id: defaultCard
      TooltipCard {
        tooltip: tipLoader.src
      }
    }
  }
}
