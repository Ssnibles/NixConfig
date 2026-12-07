{
  pkgs ? import <nixpkgs> { },
}:
pkgs.mkShell {
  packages = with pkgs; [
    python3
    uv
    ruff
    basedpyright
  ];

  # libstdc++ for manylinux wheels that bundle compiled extensions.
  buildInputs = with pkgs; [
    stdenv.cc.cc.lib
  ];

  PYTHONNOUSERSITE = "1";

  # Locales and a CA bundle are not in a bare shell.
  LANG = "C.UTF-8";
  LOCALE_ARCHIVE = "${pkgs.glibcLocales}/lib/locale/locale-archive";
  SSL_CERT_FILE = "${pkgs.cacert}/etc/ssl/certs/ca-bundle.crt";

  # uv owns the virtual environment. It is pinned to the project directory so
  # a shell entered from a subdirectory still uses the same one.
  shellHook = ''
    export LD_LIBRARY_PATH="${
      pkgs.lib.makeLibraryPath [ pkgs.stdenv.cc.cc.lib ]
    }''${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
    export UV_PROJECT_ENVIRONMENT="$PWD/.venv"
    if [ ! -d "$UV_PROJECT_ENVIRONMENT" ] && [ -f pyproject.toml ]; then
      echo "No .venv yet. 'uv run' creates it from pyproject.toml."
    fi
  '';

  meta = {
    description = "Python with uv, ruff and basedpyright";
    firstCommand = "uv run python main.py";
  };
}
