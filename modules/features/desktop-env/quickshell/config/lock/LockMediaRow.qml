pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import ".."

// Compact now-playing row for the lock screen. It shows enough to identify the
// track and control playback without adding another large card.
Item {
  id: root

  readonly property bool hasMedia: MediaService.hasPlayer
    && (MediaService.isPlaying || MediaService.trackTitle !== "")

  implicitHeight: content.implicitHeight

  RowLayout {
    id: content
    anchors.left: parent.left
    anchors.right: parent.right
    anchors.top: parent.top
    spacing: Config.spaceMd

    CoverArt {
      Layout.alignment: Qt.AlignVCenter
      artSize: Config.space2xl
      glyphSize: Config.iconSizeLg
      source: MediaService.artSource
    }

    ColumnLayout {
      Layout.fillWidth: true
      Layout.alignment: Qt.AlignVCenter
      spacing: Config.space2xs

      Text {
        Layout.fillWidth: true
        text: MediaService.trackTitle || "Unknown Track"
        color: MediaColours.palette.text
        font.family: Session.sansFont
        font.pixelSize: Config.fontSizeMd
        font.bold: true
        elide: Text.ElideRight
        maximumLineCount: 1
      }

      Text {
        Layout.fillWidth: true
        text: MediaService.trackArtist || "Unknown Artist"
        color: MediaColours.palette.detail
        font.family: Session.sansFont
        font.pixelSize: Config.fontSizeSm
        elide: Text.ElideRight
        maximumLineCount: 1
      }

      Item {
        Layout.fillWidth: true
        Layout.preferredHeight: Config.space2xs
        visible: MediaService.lastLength > 0 && !MediaService.isLive

        Rectangle {
          anchors.fill: parent
          radius: height / 2
          color: MediaColours.palette.track
        }

        Rectangle {
          width: parent.width * Math.max(0, Math.min(1, MediaService.progress))
          height: parent.height
          radius: height / 2
          color: MediaColours.palette.accent
        }
      }
    }

    PlaybackControls {
      Layout.alignment: Qt.AlignVCenter
      canPrevious: MediaService.canGoPrevious
      canNext: MediaService.canGoNext
      isPlaying: MediaService.isPlaying
      accentColour: MediaColours.palette.accent
      onAccentColour: MediaColours.palette.onAccent
      sideIconColour: MediaColours.palette.text
      sideHoverColour: MediaColours.palette.pillStrong
      sideHoverIconColour: MediaColours.palette.accent
      onPreviousClicked: MediaService.previous()
      onPlayPauseClicked: MediaService.playPause()
      onNextClicked: MediaService.next()
    }
  }
}
