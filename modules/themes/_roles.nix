# Derives Material 3-style role tokens from a palette and its polarity.
{ lib }:
let
  palette = import ./_palette.nix { inherit lib; };
in
{ colours, variant }:
let
  c = colours;
  isDark = variant == "dark";
  inherit (palette)
    bestOnColour
    contrastRatio
    ensureContrast
    mix
    ;

  containerWeight = if isDark then 0.36 else 0.22;
  onContainerWeight = if isDark then 0.25 else 0.45;

  tonalSurface = colour: mix c.bg colour containerWeight;

  ensure =
    colour: background: ratio:
    ensureContrast {
      inherit colour background ratio;
    };

  tonalOn =
    colour:
    let
      container = tonalSurface colour;
      preferred = mix c.fg colour onContainerWeight;
    in
    if contrastRatio preferred container >= 4.5 then
      preferred
    else if contrastRatio c.fg container >= 4.5 then
      c.fg
    else
      ensure (
        if contrastRatio preferred container >= contrastRatio c.fg container then preferred else c.fg
      ) container 4.5;

  surface = c.bg;
  surfaceContainerLowest = mix c.bg (if isDark then "000000" else "ffffff") (
    if isDark then 0.22 else 0.45
  );
  surfaceContainerLow = c.bgRaised;
  surfaceContainer = mix c.bgRaised c.bgSubtle 0.4;
  surfaceContainerHigh = c.bgSubtle;
  surfaceContainerHighest = mix c.bgSubtle c.fg (if isDark then 0.10 else 0.05);

  # The highest surface is the worst case for text and icons in both polarities.
  textSurface = surfaceContainerHighest;

  primary = ensure c.accent textSurface 4.5;
  secondary = ensure c.teal textSurface 4.5;
  tertiary = ensure c.purple textSurface 4.5;
  error = ensure c.red textSurface 4.5;
  success = ensure c.green textSurface 4.5;
  warning = ensure c.yellow textSurface 4.5;

  onPrimary = ensure (bestOnColour primary) primary 4.5;
  onSecondary = ensure (bestOnColour secondary) secondary 4.5;
  onTertiary = ensure (bestOnColour tertiary) tertiary 4.5;
  onError = ensure (bestOnColour error) error 4.5;
  onSuccess = ensure (bestOnColour success) success 4.5;
  onWarning = ensure (bestOnColour warning) warning 4.5;
in
{
  inherit
    surface
    surfaceContainerLowest
    surfaceContainerLow
    surfaceContainer
    surfaceContainerHigh
    surfaceContainerHighest
    ;

  onSurface = ensure c.fg textSurface 4.5;
  onSurfaceVariant = ensure (mix c.fgMid c.fg (if isDark then 0.25 else 0.15)) textSurface 4.5;
  outline = ensure (mix c.fgDim c.fgMid 0.4) textSurface 3.0;
  # Subtle dividers and card borders keep the palette's low-contrast value so
  # cards do not turn into bright outlines; readable outlines use `outline`.
  outlineVariant = c.border;

  inherit
    primary
    onPrimary
    secondary
    onSecondary
    tertiary
    onTertiary
    error
    onError
    success
    onSuccess
    warning
    onWarning
    ;

  primaryContainer = tonalSurface primary;
  onPrimaryContainer = tonalOn primary;
  secondaryContainer = tonalSurface secondary;
  onSecondaryContainer = tonalOn secondary;
  tertiaryContainer = tonalSurface tertiary;
  onTertiaryContainer = tonalOn tertiary;
  errorContainer = tonalSurface error;
  onErrorContainer = tonalOn error;

  inverseSurface = c.fg;
  inverseOnSurface = ensure c.bg c.fg 4.5;
  inversePrimary = ensure (mix c.accent c.bg (if isDark then 0.3 else 0.2)) c.fg 4.5;
}
