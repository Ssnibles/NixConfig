{
  pkgs ? import <nixpkgs> { },
}:
pkgs.mkShell {
  packages = with pkgs; [
    nodejs
    pnpm
    typescript
    typescript-language-server
    prettier
  ];

  # Corepack would fetch a package manager over the network and shadow the
  # pinned pnpm, so keep it out of the way.
  COREPACK_ENABLE_STRICT = "0";

  # Locales and a CA bundle are not in a bare shell.
  LANG = "C.UTF-8";
  LOCALE_ARCHIVE = "${pkgs.glibcLocales}/lib/locale/locale-archive";
  SSL_CERT_FILE = "${pkgs.cacert}/etc/ssl/certs/ca-bundle.crt";

  meta = {
    description = "Node.js with pnpm, TypeScript and prettier";
    firstCommand = "pnpm dev";
  };
}
