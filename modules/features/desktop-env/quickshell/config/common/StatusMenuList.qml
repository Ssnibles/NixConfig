pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import ".."

// Scrollable list shared by the network and Bluetooth menus: the rows, an
// overlay scrollbar that reserves its gutter, and a centred empty state.
Item {
  id: root

  property alias model: list.model
  property alias delegate: list.delegate
  property string emptyText: ""
  // Set false to keep the rows hidden and show the empty state, e.g. while
  // Bluetooth is off.
  property bool contentAvailable: true

  readonly property int gutter: bar.gutter

  Layout.fillWidth: true
  Layout.fillHeight: true

  ListView {
    id: list
    anchors.fill: parent
    visible: count > 0 && root.contentAvailable
    clip: true
    spacing: Config.spaceSm
  }

  ThinScrollBar {
    id: bar
    view: list
  }

  EmptyState {
    anchors.centerIn: parent
    visible: !root.contentAvailable || list.count === 0
    label: root.emptyText
  }
}
