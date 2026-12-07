{
  pkgs ? import <nixpkgs> { },
}:
pkgs.mkShell {
  packages = with pkgs; [
    gcc
    gnumake
    cmake
    ninja
    pkg-config
    gdb
    clang-tools
    ccls
    valgrind
  ];

  CMAKE_EXPORT_COMPILE_COMMANDS = "ON";

  # Locales and a CA bundle are not in a bare shell.
  LANG = "C.UTF-8";
  LOCALE_ARCHIVE = "${pkgs.glibcLocales}/lib/locale/locale-archive";
  SSL_CERT_FILE = "${pkgs.cacert}/etc/ssl/certs/ca-bundle.crt";

  meta = {
    description = "C and C++ with CMake, Ninja, gdb and clangd";
    firstCommand = "cmake -S . -B build && cmake --build build";
  };
}
