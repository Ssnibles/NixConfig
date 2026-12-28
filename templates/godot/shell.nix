{
  pkgs ? import <nixpkgs> { },
}:
pkgs.mkShell {
  packages = with pkgs; [
    godot_4
    gdtoolkit_4

    cargo
    rustc
    rustfmt
    clippy
    rust-analyzer
    cargo-watch

    pkg-config
    llvmPackages.libclang
  ];

  # gdext's build script uses bindgen, which loads libclang at build time.
  LIBCLANG_PATH = "${pkgs.llvmPackages.libclang.lib}/lib";
  RUST_BACKTRACE = "1";

  # Locales and a CA bundle are not in a bare shell.
  LANG = "C.UTF-8";
  LOCALE_ARCHIVE = "${pkgs.glibcLocales}/lib/locale/locale-archive";
  SSL_CERT_FILE = "${pkgs.cacert}/etc/ssl/certs/ca-bundle.crt";

  meta = {
    description = "Godot 4 with Rust (gdext), cargo-watch and GDScript tools";
    firstCommand = "godot --editor --path .";
  };
}
