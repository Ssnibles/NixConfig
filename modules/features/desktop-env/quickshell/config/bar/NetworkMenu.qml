pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import "../Utils.js" as Utils
import ".."

// Wi-Fi network list shown from the network pill and the command centre.
ColumnLayout {
  id: root

  property var pendingNetwork: null
  property string password: ""

  anchors.fill: parent
  anchors.margins: Config.spaceLg
  spacing: Config.spaceLg
  focus: true

  Component.onCompleted: NetworkService.scanWifi()

  function selectNetwork(network) {
    if (!network) return
    root.pendingNetwork = null
    root.password = ""
    if (network.connected) {
      NetworkService.disconnectNetwork(network)
      return
    }
    if (!network.known && NetworkService.isSecured(network)) {
      root.pendingNetwork = network
      root.password = ""
      passwordInput.text = ""
      return
    }
    NetworkService.connectNetwork(network)
  }

  function submitPassword() {
    if (!root.pendingNetwork) return
    NetworkService.connectNetwork(root.pendingNetwork, root.password)
    root.pendingNetwork = null
    root.password = ""
    passwordInput.text = ""
    root.forceActiveFocus()
  }

  function cancelPassword() {
    root.pendingNetwork = null
    root.password = ""
    passwordInput.text = ""
    UiState.closeStatusMenu()
  }

  MenuActions {
    IconButton {
      buttonSize: Config.buttonSizeSm
      iconSize: Config.iconSizeSm
      icon: "󰑐"
      onClicked: NetworkService.scanWifi()
    }
  }

  StatusMenuList {
    id: networkList
    model: NetworkService.wifiNetworks
    emptyText: NetworkService.wifiAvailable ? "No networks found" : "Wi-Fi unavailable"

    delegate: StatusMenuRow {
      required property var modelData

      width: networkList.width - networkList.gutter
      icon: Utils.wifiSignalIcon(modelData.signalStrength)
      iconColour: modelData.connected ? Colours.primary : Colours.contentSurfaceVariant
      label: modelData.name
      labelBold: modelData.connected
      onClicked: root.selectNetwork(modelData)

      Text {
        visible: NetworkService.isSecured(modelData)
        text: "󰌾"
        color: Colours.outline
        font.family: Session.monoFont
        font.pixelSize: Config.iconSizeSm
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

  ColumnLayout {
    Layout.fillWidth: true
    visible: root.pendingNetwork !== null
    spacing: Config.spaceXs

    onVisibleChanged: {
      if (!visible) return
      passwordInput.text = ""
      root.password = ""
      passwordInput.forceActiveFocus()
    }

    Text {
      Layout.fillWidth: true
      text: "Password for " + (root.pendingNetwork ? root.pendingNetwork.name : "")
      color: Colours.contentSurfaceVariant
      font.family: Session.sansFont
      font.pixelSize: Config.fontSizeSm
      elide: Text.ElideRight
    }

    RowLayout {
      spacing: Config.spaceSm

      Rectangle {
        Layout.fillWidth: true
        Layout.preferredHeight: Config.space2xl
        radius: Config.itemRadiusSm
        color: Colours.surfaceContainerHigh
        border.width: Config.borderWidth
        border.color: passwordInput.activeFocus ? Colours.primary : Colours.outlineVariant

        TextInput {
          id: passwordInput
          anchors.fill: parent
          anchors.leftMargin: Config.spaceMd
          anchors.rightMargin: Config.spaceMd
          verticalAlignment: TextInput.AlignVCenter
          echoMode: TextInput.Password
          color: Colours.contentSurface
          selectionColor: Colours.primary
          selectedTextColor: Colours.contentPrimary
          font.family: Session.sansFont
          font.pixelSize: Config.fontSizeMd
          onTextChanged: root.password = text
          onAccepted: root.submitPassword()
          Keys.onEscapePressed: function(event) {
            root.cancelPassword()
            event.accepted = true
          }
        }

        Text {
          anchors.verticalCenter: parent.verticalCenter
          anchors.left: parent.left
          anchors.leftMargin: Config.spaceMd
          visible: passwordInput.text === ""
          text: "Password"
          color: Colours.outline
          font.family: Session.sansFont
          font.pixelSize: Config.fontSizeMd
        }
      }

      IconButton {
        buttonSize: Config.buttonSizeSm
        radius: Config.itemRadiusSm
        icon: "󰄬"
        iconColour: Colours.primary
        Layout.alignment: Qt.AlignVCenter
        onClicked: root.submitPassword()
      }

      IconButton {
        buttonSize: Config.buttonSizeSm
        radius: Config.itemRadiusSm
        icon: "󰅖"
        Layout.alignment: Qt.AlignVCenter
        onClicked: root.cancelPassword()
      }
    }
  }

  MenuFooterButton {
    label: "Open network manager"
    onClicked: {
      UiState.closeStatusMenu()
      NetworkService.openNetworkManager()
    }
  }
}
