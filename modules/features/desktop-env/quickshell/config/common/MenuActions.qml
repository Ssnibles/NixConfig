pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import ".."

// Action row at the top of the status menus. Callers add their own controls;
// the row keeps them on the right and the close button last.
RowLayout {
  id: root

  default property alias actions: trailing.data

  Layout.fillWidth: true
  spacing: Config.spaceSm

  Item {
    Layout.fillWidth: true
  }

  Row {
    id: trailing
    spacing: Config.spaceSm
  }

  IconButton {
    buttonSize: Config.buttonSizeSm
    iconSize: Config.iconSizeSm
    icon: "󰅖"
    onClicked: UiState.closeStatusMenu()
  }
}
