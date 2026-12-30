# Pure colour conversion helpers shared by theme and application modules.
{ lib }:
let
  hexToRgb =
    hex:
    let
      h = lib.removePrefix "#" hex;
      byte = offset: lib.fromHexString (builtins.substring offset 2 h);
    in
    [
      (byte 0)
      (byte 2)
      (byte 4)
    ];

  rgbToHex =
    rgb:
    lib.concatMapStrings (
      channel: lib.strings.fixedWidthString 2 "0" (lib.strings.toLower (lib.toHexString channel))
    ) rgb;

  # Nix has no float power operator. Split x^2.4 into x^2 times the fifth root
  # of x^2, found by binary search.
  pow24 =
    x:
    let
      square = x * x;
      fifthRoot =
        value:
        let
          search =
            iterations: low: high:
            if iterations == 0 then
              (low + high) / 2.0
            else
              let
                mid = (low + high) / 2.0;
                fifth = mid * mid * mid * mid * mid;
              in
              if fifth > value then search (iterations - 1) low mid else search (iterations - 1) mid high;
        in
        search 14 0.0 1.0;
    in
    square * fifthRoot square;

  toLinear = value: if value <= 0.04045 then value / 12.92 else pow24 ((value + 0.055) / 1.055);

  relativeLuminance =
    hex:
    let
      rgb = map (channel: toLinear (channel / 255.0)) (hexToRgb hex);
    in
    0.2126 * (builtins.elemAt rgb 0)
    + 0.7152 * (builtins.elemAt rgb 1)
    + 0.0722 * (builtins.elemAt rgb 2);
in
rec {
  inherit
    hexToRgb
    relativeLuminance
    rgbToHex
    ;

  mix =
    a: b: weightB:
    let
      ra = hexToRgb a;
      rb = hexToRgb b;
      blend =
        i:
        builtins.floor ((builtins.elemAt ra i) * (1.0 - weightB) + (builtins.elemAt rb i) * weightB + 0.5);
    in
    rgbToHex [
      (blend 0)
      (blend 1)
      (blend 2)
    ];

  contrastRatio =
    a: b:
    let
      la = relativeLuminance a;
      lb = relativeLuminance b;
      hi = if la > lb then la else lb;
      lo = if la > lb then lb else la;
    in
    (hi + 0.05) / (lo + 0.05);

  bestOnColour =
    colour:
    if contrastRatio colour "ffffff" >= contrastRatio colour "000000" then "ffffff" else "000000";

  # Move a colour toward whichever extreme contrasts with the background until
  # the requested WCAG ratio is met. Returns the original colour when it
  # already passes.
  ensureContrast =
    {
      colour,
      background,
      ratio,
    }:
    let
      current = contrastRatio colour background;
      black = contrastRatio "000000" background;
      white = contrastRatio "ffffff" background;
      extreme = if black >= white then "000000" else "ffffff";
      maxContrast = if black >= white then black else white;
      fits = weight: contrastRatio (mix colour extreme weight) background >= ratio;
      search =
        iterations: low: high:
        if iterations == 0 then
          high
        else
          let
            mid = (low + high) / 2.0;
          in
          if fits mid then search (iterations - 1) low mid else search (iterations - 1) mid high;
    in
    if current >= ratio then
      colour
    else if maxContrast < ratio then
      extreme
    else
      mix colour extreme (search 12 0.0 1.0);

  rgba =
    alpha: hex:
    let
      rgb = hexToRgb hex;
    in
    "rgba(${toString (builtins.elemAt rgb 0)}, ${toString (builtins.elemAt rgb 1)}, ${toString (builtins.elemAt rgb 2)}, ${builtins.toJSON alpha})";

  rgbUnit = hex: lib.concatMapStringsSep " " (channel: toString (channel / 255.0)) (hexToRgb hex);
}
