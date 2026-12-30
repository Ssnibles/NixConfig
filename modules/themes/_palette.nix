# Shared palette definitions and scheme validation for the theme modules.
{ lib }:
let
  colourNames = [
    "bg"
    "bgRaised"
    "bgSubtle"
    "border"
    "fg"
    "fgMid"
    "fgDim"
    "accent"
    "teal"
    "purple"
    "green"
    "yellow"
    "red"
    "orange"
  ];

  wallpaperDir = ../../assets/wallpapers;
  wallpaperNames = builtins.attrNames (
    lib.filterAttrs (_: type: type == "regular") (builtins.readDir wallpaperDir)
  );

  colour = import ../core/_colour.nix { inherit lib; };

  # Palette values are raw six-digit hex, with the # added by each consumer.
  isHexColour = value: builtins.isString value && builtins.match "[0-9a-fA-F]{6}" value != null;
  isWallpaper = value: builtins.isString value && builtins.elem value wallpaperNames;
  hasExactKeys =
    names: set:
    builtins.isAttrs set
    && builtins.all (name: builtins.hasAttr name set) names
    && builtins.length (builtins.attrNames set) == builtins.length names;

  coloursType = lib.types.addCheck (lib.types.attrsOf lib.types.str) (
    set: hasExactKeys colourNames set && builtins.all (name: isHexColour set.${name}) colourNames
  );

  schemeType = lib.types.addCheck (lib.types.attrsOf lib.types.str) (
    set:
    hasExactKeys (
      [
        "variant"
        "wallpaper"
      ]
      ++ colourNames
    ) set
    && (set.variant == "dark" || set.variant == "light")
    && isWallpaper set.wallpaper
    && builtins.all (name: isHexColour set.${name}) colourNames
  );

  schemes = {
    catppuccin-latte = {
      variant = "light";
      wallpaper = "catppuccin-latte-observatory.jpg";
      bg = "eff1f5";
      bgRaised = "e6e9ef";
      bgSubtle = "ccd0da";
      border = "ccd0da";
      fg = "4c4f69";
      fgMid = "5c5f77";
      fgDim = "7c7f93";
      accent = "1e66f5";
      teal = "179299";
      purple = "8839ef";
      green = "3f9e2b";
      yellow = "c07a19";
      red = "d20f39";
      orange = "f05901";
    };

    catppuccin-mocha = {
      variant = "dark";
      wallpaper = "spiral-dark.png";
      bg = "1e1e2e";
      bgRaised = "24273a";
      bgSubtle = "313244";
      border = "313244";
      fg = "cdd6f4";
      fgMid = "a6adc8";
      fgDim = "6c7086";
      accent = "89b4fa";
      teal = "94e2d5";
      purple = "cba6f7";
      green = "a6e3a1";
      yellow = "f9e2af";
      red = "f38ba8";
      orange = "fab387";
    };

    default-dark = {
      variant = "dark";
      wallpaper = "default-dark-highway.jpg";
      bg = "181818";
      bgRaised = "282828";
      bgSubtle = "383838";
      border = "383838";
      fg = "d8d8d8";
      fgMid = "a0a0a0";
      fgDim = "707070";
      accent = "7cafc2";
      teal = "86c1b9";
      purple = "ba8baf";
      green = "a1b56c";
      yellow = "f7ca88";
      red = "c05f5c";
      orange = "dc9656";
    };

    default-light = {
      variant = "light";
      wallpaper = "default-light-garden.jpg";
      bg = "f8f8f8";
      bgRaised = "e8e8e8";
      bgSubtle = "dfdfdf";
      border = "dfdfdf";
      fg = "383838";
      fgMid = "585858";
      fgDim = "909090";
      accent = "4b89a1";
      teal = "509c91";
      purple = "b37fa7";
      green = "83984c";
      yellow = "c97d0e";
      red = "ab4642";
      orange = "d07a2b";
    };

    dracula = {
      variant = "dark";
      wallpaper = "dracula-mountains.jpg";
      bg = "282a36";
      bgRaised = "343746";
      bgSubtle = "44475a";
      border = "44475a";
      fg = "f8f8f2";
      fgMid = "bfc2d6";
      fgDim = "6272a4";
      accent = "bd93f9";
      teal = "8be9fd";
      purple = "ff79c6";
      green = "50fa7b";
      yellow = "f1fa8c";
      red = "ff5555";
      orange = "ffb86c";
    };

    everforest-dark = {
      variant = "dark";
      wallpaper = "everforest-leaves.jpg";
      bg = "2d353b";
      bgRaised = "343f44";
      bgSubtle = "3d484d";
      border = "3d484d";
      fg = "d8cfba";
      fgMid = "9da9a0";
      fgDim = "7a8478";
      accent = "7fbbb3";
      teal = "83c092";
      purple = "d699b6";
      green = "a7c080";
      yellow = "dbbc7f";
      red = "e67e80";
      orange = "e69875";
    };

    everforest-light = {
      variant = "light";
      wallpaper = "sheppard.jpg";
      bg = "fdf6e3";
      bgRaised = "f4f0d9";
      bgSubtle = "e6e2cc";
      border = "e6e2cc";
      fg = "465157";
      fgMid = "6a7869";
      fgDim = "859282";
      accent = "3588b5";
      teal = "33a077";
      purple = "dd61b6";
      green = "859701";
      yellow = "b98500";
      red = "f85552";
      orange = "e9680b";
    };

    gruvbox-dark = {
      variant = "dark";
      wallpaper = "gruvbox-forest.jpg";
      bg = "282828";
      bgRaised = "3c3836";
      bgSubtle = "504945";
      border = "504945";
      fg = "ebdbb2";
      fgMid = "a89984";
      fgDim = "7b6f66";
      accent = "83a598";
      teal = "8ec07c";
      purple = "d3869b";
      green = "b8bb26";
      yellow = "fabd2f";
      red = "fb4934";
      orange = "fe8019";
    };

    gruvbox-dark-hard = {
      variant = "dark";
      wallpaper = "gruvbox-staircase.jpg";
      bg = "1d2021";
      bgRaised = "2d3132";
      bgSubtle = "3d4345";
      border = "3d4345";
      fg = "d5c4a1";
      fgMid = "a89984";
      fgDim = "746960";
      accent = "83a598";
      teal = "8ec07c";
      purple = "d3869b";
      green = "b8bb26";
      yellow = "fabd2f";
      red = "fb4934";
      orange = "fe8019";
    };

    gruvbox-light-hard = {
      variant = "light";
      wallpaper = "gruvbox-room.jpg";
      bg = "f9f5d7";
      bgRaised = "eee8d0";
      bgSubtle = "e2dcc5";
      border = "e2dcc5";
      fg = "504945";
      fgMid = "7c7063";
      fgDim = "9a8b78";
      accent = "076678";
      teal = "649a66";
      purple = "8f3f71";
      green = "79740e";
      yellow = "b57614";
      red = "9d0006";
      orange = "af3a03";
    };

    nord = {
      variant = "dark";
      wallpaper = "nord-waterfront.jpg";
      bg = "2e3440";
      bgRaised = "3b4252";
      bgSubtle = "434c5e";
      border = "434c5e";
      fg = "eceff4";
      fgMid = "a5b4c8";
      fgDim = "6f7d98";
      accent = "88c0d0";
      teal = "8fbcbb";
      purple = "b48ead";
      green = "a3be8c";
      yellow = "ebcb8b";
      red = "cc8188";
      orange = "d08770";
    };

    rose-pine = {
      variant = "dark";
      wallpaper = "rose-pine-river.jpg";
      bg = "191724";
      bgRaised = "1f1d2e";
      bgSubtle = "26233a";
      border = "26233a";
      fg = "e0def4";
      fgMid = "908caa";
      fgDim = "6e6a86";
      accent = "c4a7e7";
      teal = "9ccfd8";
      purple = "3885a4";
      green = "3e8fb0";
      yellow = "f6c177";
      red = "eb6f92";
      orange = "ebbcba";
    };

    rose-pine-dawn = {
      variant = "light";
      wallpaper = "rose-pine-dawn-flowers.jpg";
      bg = "faf4ed";
      bgRaised = "f5ede3";
      bgSubtle = "f2e9de";
      border = "f2e9de";
      fg = "4e4a6d";
      fgMid = "797593";
      fgDim = "938ea1";
      accent = "8d76a7";
      teal = "d1706c";
      purple = "907aa9";
      green = "286983";
      yellow = "c87c15";
      red = "b4637a";
      orange = "c87c15";
    };

    rose-pine-moon = {
      variant = "dark";
      wallpaper = "rose-pine-moon.jpg";
      bg = "232136";
      bgRaised = "2a273f";
      bgSubtle = "312f44";
      border = "312f44";
      fg = "e0def4";
      fgMid = "938fad";
      fgDim = "6e6a86";
      accent = "c4a7e7";
      teal = "9ccfd8";
      purple = "3c8fb0";
      green = "3e8fb0";
      yellow = "f6c177";
      red = "eb6f92";
      orange = "ebbcba";
    };

    solarized-dark = {
      variant = "dark";
      wallpaper = "lighthouse.jpg";
      bg = "002b36";
      bgRaised = "073642";
      bgSubtle = "0d4655";
      border = "0d4655";
      fg = "b5c2c2";
      fgMid = "839496";
      fgDim = "5d757c";
      accent = "3a99db";
      teal = "2aa198";
      purple = "7e82cb";
      green = "859900";
      yellow = "b58900";
      red = "e35b59";
      orange = "e75a1f";
    };

    solarized-light = {
      variant = "light";
      wallpaper = "solarized-light-meadow.jpg";
      bg = "fdf6e3";
      bgRaised = "eee8d5";
      bgSubtle = "e6dfcb";
      border = "e6dfcb";
      fg = "425258";
      fgMid = "62777f";
      fgDim = "819191";
      accent = "2485ca";
      teal = "299e95";
      purple = "6c71c4";
      green = "849700";
      yellow = "b38800";
      red = "dc322f";
      orange = "cb4b16";
    };

    tokyo-night = {
      variant = "dark";
      wallpaper = "tokyo-night-street.jpg";
      bg = "1a1b26";
      bgRaised = "24283b";
      bgSubtle = "292e42";
      border = "3b4261";
      fg = "c0caf5";
      fgMid = "9aa5ce";
      fgDim = "5c6592";
      accent = "7aa2f7";
      teal = "7dcfff";
      purple = "bb9af7";
      green = "9ece6a";
      yellow = "e0af68";
      red = "f7768e";
      orange = "ff9e64";
    };

    vague = {
      variant = "dark";
      wallpaper = "blackbird.jpg";
      bg = "141415";
      bgRaised = "1c1c24";
      bgSubtle = "252530";
      border = "252530";
      fg = "cdcdcd";
      fgMid = "878787";
      fgDim = "606079";
      accent = "6e94b2";
      teal = "b4d4cf";
      purple = "bb9dbd";
      green = "7fa563";
      yellow = "f3be7c";
      red = "d8647e";
      orange = "e8b589";
    };

    vague-light = {
      variant = "light";
      wallpaper = "girl-standing-at-sea.jpg";
      bg = "f4f2ec";
      bgRaised = "eae7df";
      bgSubtle = "dedad0";
      border = "dedad0";
      fg = "2c2c33";
      fgMid = "666670";
      fgDim = "8c8b96";
      accent = "5a839f";
      teal = "4f8d86";
      purple = "8a6f8c";
      green = "5f7f45";
      yellow = "b17f36";
      red = "a94b62";
      orange = "b3743f";
    };
  };
in
{
  inherit (colour)
    bestOnColour
    contrastRatio
    ensureContrast
    mix
    ;
  inherit
    colourNames
    coloursType
    schemeType
    schemes
    wallpaperNames
    ;
}
