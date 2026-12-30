pragma ComponentBehavior: Bound
import QtQuick
import ".."

Item {
  id: root

  property var screen: null
  property var workspaces: {
    var _dep = WmService.workspacesDependency
    return WmService.getWorkspaces(root.screen ? root.screen.name : "")
  }
  property bool horizontal: false
  property bool shown: true

  visible: root.shown

  property int dotSize: Config.workspaceDotSize
  property int dotSizeFocused: Config.workspaceDotSizeFocused
  property int dotSpacing: Config.workspaceDotSpacing

  property color dotColourFocused: Colours.primary
  property color dotColourActive: Colours.contentSurfaceVariant
  property color dotColourUrgent: Colours.error
  property color dotColourEmpty: Colours.outline

  readonly property int focusedIndex: {
    if (!workspaces || workspaces.length === 0) return 0
    for (var i = 0; i < workspaces.length; i++) {
      var w = workspaces[i]
      if (w && (w.is_focused || w.isFocused)) return i
    }
    for (var j = 0; j < workspaces.length; j++) {
      var wj = workspaces[j]
      if (wj && (wj.is_active || wj.isActive)) return j
    }
    return 0
  }

  property real pillStart: 0
  property real pillEnd: 0
  property bool _initialAnimDone: false

  // Two-phase morph: stretch the leading edge, then snap it shut with a bounce.
  SequentialAnimation {
    id: morphAnim

    property real startFrom: 0
    property real startTo: 0
    property real endFrom: 0
    property real endTo: 0
    property bool isForward: true

    // Phase 1: Stretch leading edge across workspaces into a liquid capsule
    ParallelAnimation {
      NumberAnimation {
        target: root
        property: morphAnim.isForward ? "pillEnd" : "pillStart"
        from: morphAnim.isForward ? morphAnim.endFrom : morphAnim.startFrom
        to: morphAnim.isForward ? morphAnim.endTo : morphAnim.startTo
        duration: Config.animFastMs
        easing.type: Easing.OutQuad
      }
      NumberAnimation {
        target: root
        property: morphAnim.isForward ? "pillStart" : "pillEnd"
        from: morphAnim.isForward ? morphAnim.startFrom : morphAnim.endFrom
        to: morphAnim.isForward
          ? (morphAnim.startFrom + (morphAnim.startTo - morphAnim.startFrom) * 0.2)
          : (morphAnim.endFrom + (morphAnim.endTo - morphAnim.endFrom) * 0.2)
        duration: Config.animFastMs
        easing.type: Easing.OutQuad
      }
    }

    // Phase 2: Snap trailing edge forward with elastic bounce into target
    ParallelAnimation {
      NumberAnimation {
        target: root
        property: morphAnim.isForward ? "pillStart" : "pillEnd"
        to: morphAnim.isForward ? morphAnim.startTo : morphAnim.endTo
        duration: Config.animFastMs
        easing.type: Easing.OutBack
        easing.overshoot: 1.15
      }
      NumberAnimation {
        target: root
        property: morphAnim.isForward ? "pillEnd" : "pillStart"
        to: morphAnim.isForward ? morphAnim.endTo : morphAnim.startTo
        duration: Config.animFastMs
        easing.type: Easing.OutCubic
      }
    }
  }

  function updatePillTarget() {
    var count = (workspaces && workspaces.length) ? workspaces.length : 0
    if (count === 0) return

    var k = root.focusedIndex
    var step = root.dotSize + root.dotSpacing
    var targetS = k * step
    var targetE = targetS + root.dotSizeFocused

    if (!_initialAnimDone) {
      pillStart = targetS
      pillEnd = targetE
      _initialAnimDone = true
      return
    }

    // Nothing moved: don't restart the morph animation (and its bindings) when a
    // workspace update left the focused slot where it was.
    if (targetS === pillStart && targetE === pillEnd) return

    // Stop current morph if in-flight
    morphAnim.stop()

    morphAnim.startFrom = pillStart
    morphAnim.endFrom = pillEnd
    morphAnim.startTo = targetS
    morphAnim.endTo = targetE
    morphAnim.isForward = targetS >= pillStart

    morphAnim.restart()
  }

  onFocusedIndexChanged: updatePillTarget()
  onWorkspacesChanged: updatePillTarget()
  onHorizontalChanged: updatePillTarget()
  Component.onCompleted: updatePillTarget()

  readonly property int trackLength: (root.workspaces && root.workspaces.length > 0)
    ? (root.dotSizeFocused + (root.workspaces.length - 1) * (root.dotSize + root.dotSpacing))
    : root.dotSize

  implicitWidth: root.horizontal ? root.trackLength : root.dotSize
  implicitHeight: root.horizontal ? root.dotSize : root.trackLength

  width: implicitWidth
  height: implicitHeight

  Item {
    anchors.fill: parent

    // Sliding Morphing Focused Pill
    Rectangle {
      color: root.dotColourFocused
      radius: Math.min(width, height) / 2
      antialiasing: true
      z: 2

      x: root.horizontal ? Math.min(root.pillStart, root.pillEnd) : 0
      y: root.horizontal ? 0 : Math.min(root.pillStart, root.pillEnd)
      width: root.horizontal ? Math.max(Math.abs(root.pillEnd - root.pillStart), root.dotSize) : root.dotSize
      height: root.horizontal ? root.dotSize : Math.max(Math.abs(root.pillEnd - root.pillStart), root.dotSize)
    }

    // Workspace Slots (Background Dots)
    Repeater {
      // Model on the count so delegates survive updates that keep the same number
      // of workspaces; each delegate binds its element out of the array instead
      // of the Repeater tearing down and rebuilding every dot on each change.
      model: root.workspaces ? root.workspaces.length : 0

      delegate: Item {
        id: dotItem
        required property int index
        // Bind the element out of the array under a local name so it doesn't
        // shadow the Repeater's context properties.
        readonly property var ws: (root.workspaces && index < root.workspaces.length) ? root.workspaces[index] : null

        readonly property bool isFocused: index === root.focusedIndex
        readonly property bool isActive: ws ? (ws.is_active || ws.isActive || false) : false
        readonly property bool isUrgent: ws ? (ws.is_urgent || ws.isUrgent || false) : false
        readonly property bool isOccupied: ws ? (ws.is_occupied || ws.isOccupied || (ws.client_count !== undefined && ws.client_count > 0) || false) : false

        readonly property real targetPos: {
          var step = root.dotSize + root.dotSpacing
          var extra = root.dotSizeFocused - root.dotSize
          return index * step + (index > root.focusedIndex ? extra : 0)
        }

        readonly property real targetSize: isFocused ? root.dotSizeFocused : root.dotSize

        x: root.horizontal ? targetPos : 0
        y: root.horizontal ? 0 : targetPos
        width: root.horizontal ? targetSize : root.dotSize
        height: root.horizontal ? root.dotSize : targetSize

        Behavior on x {
          enabled: root.horizontal
          NumberAnimation { duration: Config.animNormalMs; easing.type: Easing.OutCubic }
        }
        Behavior on y {
          enabled: !root.horizontal
          NumberAnimation { duration: Config.animNormalMs; easing.type: Easing.OutCubic }
        }
        Behavior on width {
          enabled: root.horizontal
          NumberAnimation { duration: Config.animNormalMs; easing.type: Easing.OutCubic }
        }
        Behavior on height {
          enabled: !root.horizontal
          NumberAnimation { duration: Config.animNormalMs; easing.type: Easing.OutCubic }
        }

        // Unfocused status indicator (circle) inside slot
        Rectangle {
          anchors.centerIn: parent
          width: root.dotSize
          height: root.dotSize
          radius: root.dotSize / 2
          color: dotItem.isUrgent ? root.dotColourUrgent : ((dotItem.isActive || dotItem.isOccupied) ? root.dotColourActive : root.dotColourEmpty)
          opacity: dotItem.isFocused ? 0.0 : 1.0

          Behavior on opacity {
            NumberAnimation { duration: Config.animSmoothMs; easing.type: Easing.InOutQuad }
          }
          Behavior on color {
            ColorAnimation { duration: Config.animSmoothMs; easing.type: Easing.InOutQuad }
          }
        }

        MouseArea {
          anchors.fill: parent
          cursorShape: Qt.PointingHandCursor
          onClicked: {
            var wsId = dotItem.ws ? (dotItem.ws.id || (dotItem.index + 1)) : (dotItem.index + 1)
            WmService.focusWorkspace(wsId)
          }
        }
      }
    }
  }
}
