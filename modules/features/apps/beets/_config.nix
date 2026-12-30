# Renders the beets configuration.
{ directory, convertDest }:
''
  directory: ${directory}
  library: library.db
  statefile: state.pickle

  # Setting ignore replaces the built-in list. Only Unix paths and
  # Soulseek leftovers are listed here. Hidden files are covered by
  # ignore_hidden, and lost+found has to be repeated from the default.
  ignore:
    - '*~'
    - lost+found
    - INCOMPLETE*
    - .stfolder
    - .stversions
    - '@eaDir'
    - '#recycle'

  ignore_hidden: yes

  # Sidecar files that ship beside the audio. Without this list beets
  # mistakes them for tracks and the album looks short or long.
  clutter:
    - .DS_Store
    - desktop.ini
    - Thumbs.DB
    - '*.cue'
    - '*.log'
    - '*.m3u'
    - '*.m3u8'
    - '*.nfo'
    - '*.pls'
    - '*.sfv'
    - '*.txt'
    - '*.url'

  plugins:
    - musicbrainz
    - chroma
    - fetchart
    - embedart
    - lyrics
    - lastgenre
    - replaygain
    - ftintitle
    - scrub
    - convert
    - duplicates
    - missing
    - unimported
    - badfiles
    - info
    - edit
    - mbsync

  import:
    # Move downloads into the library instead of copying them, so the
    # library is the only copy and the download folder stays clean.
    move: yes
    copy: no
    write: yes
    autotag: yes
    incremental: yes
    # Leave skipped albums out of the incremental history so the next
    # run offers them again instead of hiding them for good.
    incremental_skip_later: yes
    # Every match is confirmed, and a weak match is skipped rather
    # than imported with whatever tags were already there.
    timid: yes
    detail: yes
    quiet_fallback: skip
    duplicate_action: ask
    # Stray files are not albums, and guesses at album grouping are
    # what produce strange layouts in the first place.
    singletons: no
    group_albums: no
    from_scratch: no

  match:
    # Never apply a release that has no home for tracks we hold, and
    # never silently accept one that is missing tracks we hold.
    max_rec:
      missing_tracks: none
      unmatched_tracks: low
    strong_rec_thresh: 0.02

  # Track numbers restart on each disc. Single-disc albums keep
  # "01 Title.flac"; only multi-disc albums get a disc folder, because
  # otherwise disc 1 and disc 2 both want "01 Title".
  per_disc_numbering: yes

  paths:
    'comp:true disctotal:2..': Compilations/$album%aunique{}/Disc $disc/$track $title
    'comp:true': Compilations/$album%aunique{}/$track $title
    'singleton:true': Non-Album/$artist/$title
    'disctotal:2..': $albumartist/$album%aunique{}/Disc $disc/$track $title
    default: $albumartist/$album%aunique{}/$track $title

  # FAT/exFAT-safe file names. The library is copied to microSD cards
  # for the HiBy player, which cannot store : ? * < > | " or a trailing
  # dot. Sanitising here means every copy afterwards is a plain rsync.
  # Tags keep the real punctuation, and players display tags.
  replace:
    '[\\/]': _
    '[\x00-\x1f]': _
    '[<>:"?*|]': _
    '[. ]+$': ""
    '\s+$': ""
    '^\s+': ""

  art_filename: cover

  chroma:
    auto: yes

  fetchart:
    auto: yes
    # Only trust folder images with a cover-like name, so a stray
    # screenshot cannot become the album art.
    cautious: yes
    minwidth: 500
    maxwidth: 1200
    quality: 90
    sources:
      - filesystem
      - coverart
      - itunes
      - wikipedia

  embedart:
    auto: yes
    # Never replace art that a file already carries.
    ifempty: yes

  lyrics:
    auto: yes
    # Keep the timestamps LRCLIB returns instead of stripping them to
    # plain text.
    synced: yes
    # Genius is left out on purpose. It rate-limits the shared key that
    # ships with beets and its lookups stall an import for minutes.
    sources:
      - lrclib
      - lrcmux

  lastgenre:
    auto: yes
    canonical: yes
    source: album
    # Keep the most precise genre rather than its broad parent.
    prefer_specific: yes

  replaygain:
    auto: yes
    backend: ffmpeg

  ftintitle:
    auto: yes

  scrub:
    auto: yes

  convert:
    auto: no
    # Converted copies live outside the library so they are never
    # picked up as unimported files or re-imported as duplicates.
    dest: ${convertDest}
    format: opus
    never_convert_lossy_files: yes
    embed: yes
    formats:
      opus:
        # opusenc only reads WAV, AIFF, FLAC and Ogg, so forcing the
        # conversion of an MP3 or M4A with -F will fail. Lossy files are
        # skipped unless that flag is used.
        command: opusenc --bitrate 160 $source $dest
        extension: opus
''
