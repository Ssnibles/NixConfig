pragma ComponentBehavior: Bound
import Quickshell
import QtQuick
import QtQuick.Layouts
import Quickshell.Widgets
import "../Utils.js" as Utils
import ".."

// Tray context menu rendered inside the shared tooltip window. The tile that
// owns it supplies the item and the app title.

Card {
  id: menuRoot

  property Item trayTarget: null

  width: parent ? parent.width : Config.trayMenuWidth
  height: menuCol.implicitHeight + Config.popupContentMargins * 2
  cardRadius: Config.popupRadius
  cardColour: Colours.surfaceContainerLow
  borderColour: Colours.outline

  // Shared action pill for tray menu top actions (focus, hide, toggle expand)
  component ActionPill: Pill {
    id: actRoot
    property string icon: ""
    property string label: ""
    property color activeIconColour: Colours.primary
    property color idleIconColour: Colours.contentSurfaceVariant
    property bool isBold: false
    property int textSize: Config.fontSizeSm
    pillHeight: Config.buttonSizeSm
    radius: Config.itemRadiusSm
    baseColour: "transparent"
    hoverColour: Colours.surfaceContainerHigh
    hoverHighlight: true
    border.color: "transparent"
    clickable: true

    RowLayout {
      anchors.fill: parent
      anchors.leftMargin: Config.spaceMd
      anchors.rightMargin: Config.spaceMd
      spacing: Config.spaceSm

      Text {
        visible: actRoot.icon !== ""
        text: actRoot.icon
        color: actRoot.hovered ? actRoot.activeIconColour : actRoot.idleIconColour
        font.family: Session.monoFont
        font.pixelSize: Config.iconSizeSm
        Layout.alignment: Qt.AlignVCenter
      }

      Text {
        Layout.fillWidth: true
        text: actRoot.label
        color: actRoot.hovered ? Colours.contentSurface : actRoot.idleIconColour
        font.family: Session.sansFont
        font.pixelSize: actRoot.textSize
        font.bold: actRoot.isBold
        elide: Text.ElideRight
        Layout.alignment: Qt.AlignVCenter
      }
    }
  }

  // Shared menu entry pill used for both top-level and submenu DBusMenu items
  component MenuEntryPill: Pill {
    id: entryRoot
    property var entry: null
    property bool submenuExpanded: false

    readonly property bool isEnabled: !!(entryRoot.entry && entryRoot.entry.enabled)
    readonly property string label: entryRoot.entry ? Utils.cleanMenuText(entryRoot.entry.text) : ""
    readonly property bool hasSubmenu: !!(entryRoot.entry && entryRoot.entry.hasChildren)

    visible: entryRoot.entry !== null && !entryRoot.entry.isSeparator && entryRoot.label !== ""
    pillHeight: Config.buttonSizeSm
    radius: Config.itemRadiusSm
    baseColour: "transparent"
    hoverColour: Colours.surfaceContainerHigh
    hoverHighlight: entryRoot.isEnabled
    border.color: (entryRoot.hovered && entryRoot.isEnabled) ? Colours.outlineVariant : "transparent"
    clickable: entryRoot.isEnabled
    opacity: entryRoot.isEnabled ? 1.0 : 0.45

    RowLayout {
      anchors.fill: parent
      anchors.leftMargin: Config.spaceMd
      anchors.rightMargin: Config.spaceMd
      spacing: Config.spaceSm

      Text {
        visible: entryRoot.entry ? (entryRoot.entry.buttonType !== QsMenuButtonType.None) : false
        text: {
          if (!entryRoot.entry) return ""
          var checked = entryRoot.entry.checkState === Qt.Checked
          if (entryRoot.entry.buttonType === QsMenuButtonType.RadioButton) {
            return checked ? "󰪥" : "󰝦"
          }
          return checked ? "󰄲" : "󰄱"
        }
        color: entryRoot.entry && entryRoot.entry.checkState === Qt.Checked ? Colours.primary : Colours.outline
        font.family: Session.monoFont
        font.pixelSize: Config.iconSizeSm
        Layout.alignment: Qt.AlignVCenter
      }

      Text {
        Layout.fillWidth: true
        text: entryRoot.label
        color: entryRoot.hovered ? Colours.contentSurface : Colours.contentSurfaceVariant
        font.family: Session.sansFont
        font.pixelSize: Config.fontSizeSm
        elide: Text.ElideRight
        Layout.alignment: Qt.AlignVCenter
      }

      Text {
        visible: entryRoot.hasSubmenu
        text: entryRoot.submenuExpanded ? "󰅃" : "󰅂"
        color: Colours.outline
        font.family: Session.monoFont
        font.pixelSize: Config.fontSizeSm
        Layout.alignment: Qt.AlignVCenter
      }
    }
  }

  readonly property var trayItem: menuRoot.trayTarget ? menuRoot.trayTarget.modelData : null
  readonly property string appTitle: menuRoot.trayTarget ? menuRoot.trayTarget.appTitle : "Application"
  readonly property string itemId: menuRoot.trayTarget ? menuRoot.trayTarget.itemId : ""
  readonly property bool isHiddenItem: menuRoot.trayTarget ? menuRoot.trayTarget.isHiddenItem : false

  // Lazily opened only while the context menu is actually visible
  QsMenuOpener {
    id: rootMenuOpener
    menu: (menuRoot.trayItem && menuRoot.trayItem.hasMenu) ? menuRoot.trayItem.menu : null
  }

  readonly property var menuEntries: (rootMenuOpener.children && rootMenuOpener.children.values)
    ? rootMenuOpener.children.values
    : []
  // The layout arrives over D-Bus after the card is created. The tooltip layer
  // waits for this before fading in, so the entries do not appear one by one
  // while the menu is already on screen.
  readonly property bool ready: menuRoot.menuEntries.length > 0

  Column {
    id: menuCol
    anchors.left: parent.left
    anchors.right: parent.right
    anchors.top: parent.top
    anchors.margins: Config.popupContentMargins
    spacing: Config.popupContentSpacing

    // App icon, name and optional description.
    RowLayout {
      width: parent.width
      spacing: Config.spaceMd

      IconImage {
        Layout.preferredWidth: Config.iconSizeLg
        Layout.preferredHeight: Config.iconSizeLg
        implicitSize: Config.iconSizeLg
        source: menuRoot.trayItem ? menuRoot.trayItem.icon : ""
        Layout.alignment: Qt.AlignTop | Qt.AlignLeft
      }

      Column {
        Layout.fillWidth: true
        spacing: Config.space2xs

        Text {
          width: parent.width
          text: menuRoot.appTitle
          color: Colours.contentSurface
          font.family: Session.sansFont
          font.pixelSize: Config.fontSizeMd
          font.bold: true
          elide: Text.ElideRight
        }

        Text {
          visible: !!(menuRoot.trayItem && menuRoot.trayItem.tooltipDescription)
          width: parent.width
          text: menuRoot.trayItem ? menuRoot.trayItem.tooltipDescription : ""
          color: Colours.contentSurfaceVariant
          font.family: Session.sansFont
          font.pixelSize: Config.fontSizeXs
          elide: Text.ElideRight
        }

        Text {
          visible: Config.trayShowAppIdInMenu && menuRoot.itemId !== ""
          width: parent.width
          text: menuRoot.itemId
          color: Colours.outline
          font.family: Session.monoFont
          font.pixelSize: Config.fontSizeXs
          elide: Text.ElideRight
        }
      }
    }

    Divider {
      width: parent.width
    }

    // Primary Action: Focus / Bring Up Application
    ActionPill {
      id: focusAppPill
      width: parent.width
      pillHeight: Config.buttonSizeMd
      baseColour: Colours.primaryContainer
      hoverColour: Colours.surfaceContainerHighest
      border.color: focusAppPill.hovered ? Colours.primary : Colours.outlineVariant
      activeIconColour: Colours.primary
      idleIconColour: Colours.contentPrimaryContainer
      icon: "󰀻"
      label: "Focus Application"
      isBold: true
      onClicked: if (menuRoot.trayTarget) menuRoot.trayTarget.focusApp(false)
    }

    // App-provided DBusMenu Items
    Divider {
      visible: menuRoot.menuEntries.length > 0
      width: parent.width
    }

    Repeater {
      model: menuRoot.menuEntries

      delegate: Column {
        id: entryCol
        required property var modelData
        width: menuCol.width
        spacing: Config.spaceXs

        property bool submenuOpen: false

        Divider {
          visible: entryCol.modelData ? entryCol.modelData.isSeparator : false
          width: parent.width
        }

        MenuEntryPill {
          width: parent.width
          entry: entryCol.modelData
          submenuExpanded: entryCol.submenuOpen
          onClicked: {
            if (!entryCol.modelData || !entryCol.modelData.enabled) return
            if (entryCol.modelData.hasChildren) {
              entryCol.submenuOpen = !entryCol.submenuOpen
            } else {
              entryCol.modelData.triggered()
            }
          }
        }

        QsMenuOpener {
          id: subMenuOpener
          menu: (entryCol.submenuOpen && entryCol.modelData && entryCol.modelData.hasChildren) ? entryCol.modelData : null
        }

        Column {
          visible: entryCol.submenuOpen && subMenuOpener.children && subMenuOpener.children.values.length > 0
          width: parent.width
          leftPadding: Config.spaceLg
          spacing: Config.spaceXs

          Repeater {
            model: (subMenuOpener.children && subMenuOpener.children.values) ? subMenuOpener.children.values : []

            delegate: MenuEntryPill {
              id: subEntryPill
              required property var modelData
              width: entryCol.width - Config.spaceLg
              pillHeight: Config.buttonSizeSm
              entry: subEntryPill.modelData
              onClicked: if (subEntryPill.modelData && subEntryPill.modelData.enabled) subEntryPill.modelData.triggered()
            }
          }
        }
      }
    }

    Divider {
      visible: Config.trayAllowSessionHide
      width: parent.width
    }

    // Hide / Unhide in Tray Action
    ActionPill {
      visible: Config.trayAllowSessionHide
      width: parent.width
      icon: menuRoot.isHiddenItem ? "󰈈" : "󰈉"
      label: menuRoot.isHiddenItem ? "Unhide in Tray" : "Hide from Tray"
      idleIconColour: Colours.contentSurfaceVariant
      textSize: Config.fontSizeXs
      onClicked: if (menuRoot.trayItem) TrayService.toggleTrayItemHidden(menuRoot.trayItem)
    }

    // Toggle showing the expand arrow for hidden tray items
    ActionPill {
      visible: Config.trayAllowSessionHide && (TrayService.trayHiddenCount > 0 || !UiState.trayShowExpandButton)
      width: parent.width
      icon: UiState.trayShowExpandButton ? "󰅁" : "󰅂"
      label: UiState.trayShowExpandButton ? "Hide Expand Arrow" : "Show Expand Arrow"
      idleIconColour: Colours.contentSurfaceVariant
      textSize: Config.fontSizeXs
      onClicked: UiState.trayShowExpandButton = !UiState.trayShowExpandButton
    }
  }
}
