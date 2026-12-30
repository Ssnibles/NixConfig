# Renders kitty.conf from the active palette.
{
  colours,
  fontFamily,
  fontSize,
  extraConfig,
}:
let
  c = colours;
in
''
  # One shared process keeps the GPU sprite cache warm across windows.
  allow_remote_control socket-only

  # Font.
  font_family ${fontFamily}
  font_size ${toString fontSize}

  # Padding.
  window_padding_width 10 10

  # Cursor.
  cursor_shape block
  cursor_blink_interval 0

  # Window behaviour.
  confirm_os_window_close 0
  hide_window_decorations yes

  # Scrollback and limits.
  scrollback_lines 2000
  max_image_bytes 16777216

  # Do not keep a second pager history buffer.
  scrollback_pager_history_size 0

  enable_audio_bell no
  canvas_max_size 4096
  sync_to_monitor yes
  enabled_layouts stack
  map ctrl+shift+enter no_op
  map ctrl+shift+t no_op

  # kitty_mod is ctrl+shift, so kitty's own scrollback and layout bindings
  # otherwise swallow the Neovim split resize keys. A map with no action
  # unmaps the default and passes the key to the program.
  map ctrl+shift+h
  map ctrl+shift+j
  map ctrl+shift+k
  map ctrl+shift+l

  # Colours.
  background #${c.bg}
  foreground #${c.fg}
  selection_background #${c.accent}
  selection_foreground #${c.bg}
  cursor #${c.fg}

  # ANSI palette.
  color0  #${c.bgSubtle}
  color1  #${c.red}
  color2  #${c.green}
  color3  #${c.yellow}
  color4  #${c.accent}
  color5  #${c.purple}
  color6  #${c.teal}
  color7  #${c.fg}
  color8  #${c.fgDim}
  color9  #${c.orange}
  color10 #${c.green}
  color11 #${c.yellow}
  color12 #${c.accent}
  color13 #${c.purple}
  color14 #${c.teal}
  color15 #${c.fg}

  ${extraConfig}
''
