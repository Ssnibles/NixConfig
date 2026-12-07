{
  pkgs ? import <nixpkgs> { },
}:
pkgs.mkShell {
  packages = with pkgs; [
    cargo
    rustc
    rustfmt
    clippy
    rust-analyzer

    bacon
    cargo-audit
    cargo-deny
    cargo-edit
    cargo-expand
    cargo-nextest
    cargo-outdated
    sea-orm-cli

    # Inert until RUSTC_WRAPPER=sccache is exported.
    sccache
  ];

  RUST_BACKTRACE = "1";

  # Locales and a CA bundle are not in a bare shell.
  LANG = "C.UTF-8";
  LOCALE_ARCHIVE = "${pkgs.glibcLocales}/lib/locale/locale-archive";
  SSL_CERT_FILE = "${pkgs.cacert}/etc/ssl/certs/ca-bundle.crt";

  meta = {
    description = "Rust with cargo, clippy, rustfmt and rust-analyzer";
    firstCommand = "cargo run";
  };
}
