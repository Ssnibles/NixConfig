# Renders the Shikane display profile config.
{ pkgs }:
''
  # Dual monitor setup with the external display above the laptop.
  [[profile]]
  name = "dual_laptop_external"
  exec = ["${pkgs.libnotify}/bin/notify-send -a shikane -i video-display 'Display Manager' 'Dual monitor profile applied'"]

  [[profile.output]]
  search = "n=eDP-1"
  enable = true
  scale = 1.0
  mode = "1920x1200@60Hz"
  position = "0,1440"
  adaptive_sync = false

  [[profile.output]]
  search = "n/(HDMI|DP).*"
  enable = true
  scale = 1.0
  mode = "preferred"
  position = "0,0"
  adaptive_sync = false

  # Laptop only.
  [[profile]]
  name = "laptop"
  exec = ["${pkgs.libnotify}/bin/notify-send -a shikane -i video-display 'Display Manager' 'Laptop profile applied'"]

  [[profile.output]]
  search = "n=eDP-1"
  enable = true
  scale = 1.0
  mode = "1920x1200@60Hz"
  position = "0,0"
  adaptive_sync = false

  # Turn on any connected monitor.
  [[profile]]
  name = "fallback"
  exec = ["${pkgs.libnotify}/bin/notify-send -a shikane -i video-display 'Display Manager' 'Fallback display profile applied'"]

  [[profile.output]]
  search = "n/.*"
  enable = true
  scale = 1.0
''
