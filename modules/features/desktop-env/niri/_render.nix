# Pure Niri generated palette rendering.
{ colours }:
let
  inherit (colours) bg accent border;
in
''
  overview {
    backdrop-color "#${bg}"
  }

  layout {
    focus-ring {
      active-color "#${accent}"
      inactive-color "#${border}"
    }
  }
''
