{
  pkgs ? import <nixpkgs> { },
}:
let
  scripts = import ./scripts.nix { inherit pkgs; };
in
pkgs.mkShell {
  packages = [
    pkgs.arduino-cli
    pkgs.esptool
    pkgs.picocom
    pkgs.python3
    pkgs.python3Packages.pyserial
    pkgs.clang-tools

    scripts.esp-init
    scripts.esp-boards
    scripts.esp-compile
    scripts.esp-upload
    scripts.esp-monitor
    scripts.esp-gen-lsp
  ];

  # Keep the board index and the installed cores inside the project, so a
  # project pins its own ESP32 core version.
  shellHook = ''
    export ARDUINO_DIRECTORIES_DATA="$PWD/.arduino15"
    export ARDUINO_DIRECTORIES_USER="$PWD/.arduino"
  '';

  # Locales and a CA bundle are not in a bare shell.
  LANG = "C.UTF-8";
  LOCALE_ARCHIVE = "${pkgs.glibcLocales}/lib/locale/locale-archive";
  SSL_CERT_FILE = "${pkgs.cacert}/etc/ssl/certs/ca-bundle.crt";

  meta = {
    description = "ESP32 with arduino-cli, esptool and clangd";
    firstCommand = "esp-compile";
  };
}
