{
  pkgs ? import <nixpkgs> { },
}:
pkgs.mkShell {
  packages = with pkgs; [
    go
    gopls
    gotools
    go-tools
    delve
  ];

  # Locales and a CA bundle are not in a bare shell.
  LANG = "C.UTF-8";
  LOCALE_ARCHIVE = "${pkgs.glibcLocales}/lib/locale/locale-archive";
  SSL_CERT_FILE = "${pkgs.cacert}/etc/ssl/certs/ca-bundle.crt";

  meta = {
    description = "Go with gopls, delve and the standard Go tools";
    firstCommand = "go run .";
  };
}
