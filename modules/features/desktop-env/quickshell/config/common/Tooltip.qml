pragma ComponentBehavior: Bound
import QtQuick
import ".."

// Hover trigger for the shared tooltip layer. Nest one inside a widget and set
// title/details, or pass a contentComponent for a custom card. The layer is
// resolved from the widget tree, so bar widgets need no plumbing.
Item {
  id: root

  property Item target: parent
  property string icon: ""
  property string title: ""
  property var details: []
  property color iconColour: Colours.contentSurfaceVariant
  property int showDelay: Config.popupShowDelay
  // Width cap for the card. Longer titles and details wrap below it.
  property int maxWidth: Config.popupMaxWidth
  // Fixed width for custom content that cannot size itself.
  property int contentWidth: 0
  property Component contentComponent: null
  // Custom cards hold controls, so they take pointer input by default.
  property bool interactive: root.contentComponent !== null
  // Resolved from the widget tree; set it only to render into a fixed layer.
  property var sharedWindow: TooltipHost.forItem(root)

  readonly property bool hovered: _hoverHandler.hovered
  readonly property bool shown: root.sharedWindow ? root.sharedWindow.shownTip === root : false
  readonly property bool hasContent: root.contentComponent !== null
    || root.icon !== ""
    || root.title !== ""
    || (root.details ? root.details.length > 0 : false)
  readonly property bool tipVisible: root.enabled && root.visible
    && root.hasContent && root.hovered && root._ready

  property bool _ready: false

  anchors.fill: parent

  HoverHandler { id: _hoverHandler }

  Timer {
    id: _delayTimer
    interval: root.showDelay
    onTriggered: root._ready = true
  }

  onHoveredChanged: {
    if (!root.hovered || !root.hasContent || !root.sharedWindow) {
      root._reset()
      return
    }
    // Swapping between adjacent widgets skips the delay.
    if (root.sharedWindow.recentlyActive) {
      _delayTimer.stop()
      root._ready = true
    } else {
      _delayTimer.restart()
    }
  }

  // A tooltip whose text emptied out, or whose layer disappeared, must not
  // linger on screen.
  onHasContentChanged: if (!root.hasContent) root._reset()
  onSharedWindowChanged: if (!root.sharedWindow) root._reset()

  onTipVisibleChanged: {
    if (!root.sharedWindow) return
    if (root.tipVisible) {
      root.sharedWindow.activeTip = root
    } else if (root.sharedWindow.activeTip === root) {
      root.sharedWindow.activeTip = null
    }
  }

  Component.onDestruction: {
    if (root.sharedWindow && root.sharedWindow.activeTip === root) {
      root.sharedWindow.activeTip = null
    }
  }

  function _reset() {
    _delayTimer.stop()
    root._ready = false
  }

  function openNow() {
    root._ready = true
    if (root.sharedWindow) root.sharedWindow.openNow(root)
  }

  function closeNow() {
    root._reset()
    if (root.sharedWindow) root.sharedWindow.closeNow()
  }
}
