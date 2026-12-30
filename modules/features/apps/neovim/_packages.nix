# Neovim packages, plugins and wrapper.
{
  pkgs,
  lib,
  inputs,
  home,
}:
let
  # Jars for eclipse.jdt.ls, taken from the VS Code extensions that ship the
  # java-debug adapter and the JUnit runner. nvim-jdtls loads them through
  # `init_options.bundles`; java.lua reads them from NVIM_JAVA_BUNDLES.
  extensionJars =
    extension: subdir: excluded:
    let
      dir = "${extension}/share/vscode/extensions/${subdir}/server";
    in
    map (name: "${dir}/${name}") (
      builtins.filter (name: lib.hasSuffix ".jar" name && !(builtins.elem name excluded)) (
        builtins.attrNames (builtins.readDir dir)
      )
    );

  javaBundles =
    extensionJars pkgs.vscode-extensions.vscjava.vscode-java-debug "vscjava.vscode-java-debug" [ ]
    ++ extensionJars pkgs.vscode-extensions.vscjava.vscode-java-test "vscjava.vscode-java-test" [
      "com.microsoft.java.test.runner-jar-with-dependencies.jar"
      "jacocoagent.jar"
    ];

  # JUnit console runner for neotest-java. Pinned to the version and
  # checksum the adapter expects, so :NeotestJava setup is unnecessary.
  junitVersion = "6.0.3";
  junitJar = pkgs.fetchurl {
    name = "junit-platform-console-standalone-${junitVersion}.jar";
    url = "https://repo1.maven.org/maven2/org/junit/platform/junit-platform-console-standalone/${junitVersion}/junit-platform-console-standalone-${junitVersion}.jar";
    hash = "sha256-O6DWFQr3khShQR+eovvvhk7vaLaMiaF/ZywLib/506I=";
  };

  # Neovim-specific servers, formatters, linters, debug adapters and helper
  # binaries. Language toolchains come from the project's development shell.
  extraPackages = with pkgs; [
    nixd
    lua-language-server
    pyright
    emmet-ls
    vscode-langservers-extracted
    kotlin-language-server
    jdt-language-server
    jdk
    marksman

    harper

    # qmlls wrapped with the QtQuick and Quickshell types.
    (writeShellScriptBin "qmlls" ''
      exec "${pkgs.qt6.qtdeclarative}/bin/qmlls" \
        -I "${pkgs.qt6.qtdeclarative}/lib/qt-6/qml" \
        -I "${pkgs.quickshell}/lib/qt-6/qml" \
        "$@"
    '')

    stylua
    black
    isort
    prettierd
    shfmt
    ktlint
    google-java-format

    (writeShellScriptBin "zls" ''
      export CPATH="${
        lib.makeSearchPathOutput "dev" "include" [
          wayland
          wlroots
          libxkbcommon
          libinput
          libdrm
        ]
      }:${pixman}/include/pixman-1''${CPATH:+:$CPATH}"
      export PKG_CONFIG_PATH="${
        lib.makeSearchPathOutput "dev" "lib/pkgconfig" [
          wayland
          wlroots
          pixman
          libxkbcommon
          libinput
          libdrm
          wayland-protocols
        ]
      }''${PKG_CONFIG_PATH:+:$PKG_CONFIG_PATH}"
      exec "${zls}/bin/zls" "$@"
    '')
    tinymist
    typstyle
    vtsls

    cppcheck

    python3Packages.debugpy
    lldb
    vscode-js-debug
  ];

  plugins = with pkgs.vimPlugins; [
    (nvim-treesitter.withPlugins (p: [
      p.nix
      p.lua
      p.python
      p.bash
      p.typescript
      p.javascript
      p.kotlin
      p.java
      p.markdown
      p.markdown_inline
      p.latex
      p.bibtex
      p.html
      p.http
      p.css
      p.typst
      p.c
      p.cpp
      p.zig
      p.rust
      p.go
      p.gdscript
      p.gdshader
      p.json
      p.yaml
      p.toml
      p.regex
      p.vim
      p.vimdoc
      p.query
      p.qmljs
    ]))
    nvim-treesitter-context
    nvim-treesitter-textobjects

    blink-cmp
    blink-cmp-spell
    blink-cmp-copilot
    luasnip
    friendly-snippets
    copilot-lua
    nvim-lint

    nvim-dap
    nvim-dap-view
    nvim-dap-python
    nvim-jdtls

    fzf-lua
    oil-nvim
    neo-tree-nvim
    leap-nvim
    smart-splits-nvim
    no-neck-pain-nvim

    gitsigns-nvim
    grug-far-nvim
    inc-rename-nvim

    indent-blankline-nvim

    markview-nvim
    dial-nvim
    goto-preview
    nvim-ts-autotag

    mini-nvim
    typst-preview-nvim
    rustaceanvim
    clangd_extensions-nvim
    aerial-nvim
    conform-nvim

    plenary-nvim
    nvim-nio
    guess-indent-nvim
    yanky-nvim
    neogen
    kulala-nvim
    neotest
    neotest-plenary
    neotest-python
    neotest-golang
    neotest-rust
    neotest-java
  ];

  # wrapRc = false keeps VIMINIT unset, so Neovim loads ~/.config/nvim like
  # any normal install. The plugins are injected through packpath instead.
  neovim =
    pkgs.wrapNeovimUnstable inputs.neovim-nightly.packages.${pkgs.stdenv.hostPlatform.system}.neovim
      {
        wrapRc = false;
        viAlias = true;
        vimAlias = true;
        inherit plugins;
        wrapperArgs = [
          "--prefix"
          "PATH"
          ":"
          (lib.makeBinPath extraPackages)
          "--set"
          "NVIM_JAVA_BUNDLES"
          (lib.concatStringsSep ":" javaBundles)
          "--set"
          "NVIM_JUNIT_JAR"
          "${home}/.local/share/nvim/neotest-java/${junitJar.name}"
        ];
      };
in
{
  inherit neovim junitJar;
}
