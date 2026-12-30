# Renders the generated Quickshell colour singleton.
{ lib }:
{
  colours,
  roles,
  fonts,
}:
let
  c = colours;

  # QML reserves names like onPrimary for signal handlers, so content roles
  # use the content* prefix instead of the Material on* prefix.
  qmlRoleName =
    name: if lib.hasPrefix "on" name then "content" + lib.removePrefix "on" name else name;

  roleProperties = lib.concatStringsSep "\n" (
    lib.mapAttrsToList (
      name: value: "      readonly property color ${qmlRoleName name}: \"#${value}\""
    ) roles
  );
in
lib.concatStringsSep "\n" [
  "    pragma Singleton"
  "    pragma ComponentBehavior: Bound"
  ""
  "    import Quickshell"
  "    import QtQuick"
  ""
  "    Singleton {"
  "      readonly property string monoFont: \"${fonts.monospace}\""
  "      readonly property string sansFont: \"${fonts.sans}\""
  "      readonly property string serifFont: \"${fonts.serif}\""
  ""
  "      readonly property color bg:       \"#${c.bg}\""
  "      readonly property color bgRaised: \"#${c.bgRaised}\""
  "      readonly property color bgSubtle: \"#${c.bgSubtle}\""
  "      readonly property color border:   \"#${c.border}\""
  "      readonly property color fg:       \"#${c.fg}\""
  "      readonly property color fgMid:    \"#${c.fgMid}\""
  "      readonly property color fgDim:    \"#${c.fgDim}\""
  "      readonly property color accent:   \"#${c.accent}\""
  "      readonly property color teal:     \"#${c.teal}\""
  "      readonly property color purple:   \"#${c.purple}\""
  "      readonly property color green:    \"#${c.green}\""
  "      readonly property color yellow:   \"#${c.yellow}\""
  "      readonly property color red:      \"#${c.red}\""
  "      readonly property color orange:   \"#${c.orange}\""
  ""
  "      // Material 3 colour roles for surface and emphasis hierarchy."
  roleProperties
  "    }"
  ""
]
