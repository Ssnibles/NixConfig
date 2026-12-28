{
  pkgs ? import <nixpkgs> { },
}:
pkgs.mkShell {
  packages = with pkgs; [
    lua5_4
    lua5_4.pkgs.luarocks
    lua-language-server
    stylua
  ];

  # Locales and a CA bundle are not in a bare shell.
  LANG = "C.UTF-8";
  LOCALE_ARCHIVE = "${pkgs.glibcLocales}/lib/locale/locale-archive";
  SSL_CERT_FILE = "${pkgs.cacert}/etc/ssl/certs/ca-bundle.crt";

  meta = {
    description = "Lua 5.4 with LuaRocks, lua-language-server and stylua";
    firstCommand = "lua main.lua";
  };
}
