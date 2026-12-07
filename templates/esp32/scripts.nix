# ESP32 shell scripts.
# Each script resolves the project root from ESP32_ROOT, then the working
# directory, so they work from any subdirectory of the project.
{ pkgs }:
let
  root = ''"''${ESP32_ROOT:-$PWD}"'';
  config = ''"''${ESP32_ROOT:-$PWD}/arduino-cli.yaml"'';
  arduino = "${pkgs.arduino-cli}/bin/arduino-cli";
in
{
  esp-init = pkgs.writeShellScriptBin "esp-init" ''
    set -eu
    root=${root}
    echo "Updating the Arduino board index"
    ${arduino} core update-index --config-file ${config}
    echo "Installing the ESP32 core"
    ${arduino} core install esp32:esp32 --config-file ${config}
  '';

  esp-boards = pkgs.writeShellScriptBin "esp-boards" ''
    set -eu
    ${arduino} board list --config-file ${config}
  '';

  esp-compile = pkgs.writeShellScriptBin "esp-compile" ''
    set -eu
    root=${root}
    fqbn="''${1:-esp32:esp32:esp32}"
    ${arduino} compile --config-file ${config} --fqbn "$fqbn" "$root/src/src.ino"
  '';

  esp-upload = pkgs.writeShellScriptBin "esp-upload" ''
    set -eu
    root=${root}
    port="''${1:-}"
    fqbn="''${2:-esp32:esp32:esp32}"
    if [ -z "$port" ]; then
      port=$(ls /dev/ttyUSB* /dev/ttyACM* 2>/dev/null | head -n 1 || true)
    fi
    if [ -z "$port" ]; then
      echo "No serial port found. Pass one: esp-upload /dev/ttyUSB0" >&2
      exit 1
    fi
    ${arduino} upload --config-file ${config} -p "$port" --fqbn "$fqbn" "$root/src/src.ino"
  '';

  esp-monitor = pkgs.writeShellScriptBin "esp-monitor" ''
    set -eu
    port="''${1:-}"
    baud="''${2:-115200}"
    if [ -z "$port" ]; then
      port=$(ls /dev/ttyUSB* /dev/ttyACM* 2>/dev/null | head -n 1 || true)
    fi
    if [ -z "$port" ]; then
      echo "No serial port found. Pass one: esp-monitor /dev/ttyUSB0" >&2
      exit 1
    fi
    exec ${pkgs.picocom}/bin/picocom -b "$baud" "$port"
  '';

  # Clangd reads compile_commands.json from the project root.
  esp-gen-lsp = pkgs.writeShellScriptBin "esp-gen-lsp" ''
    set -eu
    root=${root}
    fqbn="''${1:-esp32:esp32:esp32}"
    ${arduino} compile --config-file ${config} --fqbn "$fqbn" \
      --only-compilation-database "$root/src/src.ino"
    build="$root/src/build"
    if [ -f "$build/compile_commands.json" ]; then
      cp "$build/compile_commands.json" "$root/compile_commands.json"
      echo "Wrote $root/compile_commands.json"
    else
      echo "No compile_commands.json under $build" >&2
      exit 1
    fi
  '';
}
