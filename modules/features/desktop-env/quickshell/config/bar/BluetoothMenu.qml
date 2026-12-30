pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import ".."

// Paired Bluetooth devices shown from the Bluetooth pill and the command centre.
ColumnLayout {
  id: root

  anchors.fill: parent
  anchors.margins: Config.spaceLg
  spacing: Config.spaceLg

  MenuActions {
    Pill {
      pillHeight: Config.pillHeightHorizontal
      padding: Config.pillPaddingHorizontal
      radius: Config.itemRadiusSm
      baseColour: BluetoothService.btPowered ? Colours.primaryContainer : "transparent"
      hoverColour: BluetoothService.btPowered ? Colours.primaryContainer : Colours.surfaceContainerHigh
      border.color: BluetoothService.btPowered ? Colours.primary : Colours.outlineVariant
      hoverHighlight: true
      clickable: true
      onClicked: BluetoothService.setBtPowered(!BluetoothService.btPowered)

      Text {
        anchors.centerIn: parent
        text: BluetoothService.btPowered ? "On" : "Off"
        color: BluetoothService.btPowered ? Colours.contentPrimaryContainer : Colours.contentSurfaceVariant
        font.family: Session.sansFont
        font.pixelSize: Config.fontSizeSm
      }
    }
  }

  StatusMenuList {
    id: deviceList
    model: BluetoothService.btDevices
    contentAvailable: BluetoothService.btPowered
    emptyText: BluetoothService.btPowered ? "No paired devices" : "Bluetooth is off"

    delegate: StatusMenuRow {
      required property var modelData

      width: deviceList.width - deviceList.gutter
      icon: "󰂯"
      iconColour: modelData.connected ? Colours.primary : Colours.contentSurfaceVariant
      label: modelData.deviceName || modelData.name || modelData.address
      labelBold: modelData.connected
      onClicked: BluetoothService.toggleBtDevice(modelData)

      Text {
        visible: modelData.batteryAvailable
        text: BluetoothService.deviceBattery(modelData)
        color: Colours.contentSurfaceVariant
        font.family: Session.sansFont
        font.pixelSize: Config.fontSizeXs
      }

      Text {
        visible: modelData.connected
        text: "󰄬"
        color: Colours.primary
        font.family: Session.monoFont
        font.pixelSize: Config.iconSizeSm
      }
    }
  }

  MenuFooterButton {
    label: "Open Bluetooth manager"
    onClicked: {
      UiState.closeStatusMenu()
      BluetoothService.openBluetoothManager()
    }
  }
}
