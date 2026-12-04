{
  inputs = {
    # `nixpkgs` is the default for the host systems and for every input that
    # follows it. Flip the follows between "nixpkgs-unstable" and
    # "nixpkgs-stable" to move the whole system between channels; both stay
    # available as pkgs.unstable.* / pkgs.stable.*.
    nixpkgs.follows = "nixpkgs-unstable";

    nixpkgs-stable.url = "github:nixos/nixpkgs/nixos-26.05";

    nixpkgs-unstable.url = "github:nixos/nixpkgs/nixos-unstable";

    # Weekly-updated nix-index database: powers fish/bash/zsh
    # command-not-found suggestions and `nix-locate`.
    nix-index-database = {
      url = "github:nix-community/nix-index-database";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    flake-parts.url = "github:hercules-ci/flake-parts";
    import-tree.url = "github:vic/import-tree";

    treefmt-nix = {
      url = "github:numtide/treefmt-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    pre-commit-hooks = {
      url = "github:cachix/git-hooks.nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    hjem = {
      url = "github:feel-co/hjem";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Nightly Neovim. neovim.nix wraps it and adds the plugins from Nix.
    neovim-nightly = {
      url = "github:nix-community/neovim-nightly-overlay";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    millennium = {
      url = "github:SteamClientHomebrew/Millennium?dir=packages/nix";
      inputs.nixpkgs.follows = "nixpkgs";
      # Upstream pins millennium-src to an older release that predates the
      # MILLENNIUM_LINUX_X64 option, so the 64-bit build tries to compile the
      # 32-bit sources with -m32 and fails. Track the flake's own commit.
      inputs.millennium-src.url = "github:SteamClientHomebrew/Millennium";
    };

    mangowc = {
      url = "github:mangowm/mango/main";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Local development checkouts. The default is the public fork so a fresh
    # clone evaluates anywhere; build.sh adds --override-input when the local
    # checkout exists. The runtime mango-dev wrapper also prefers
    # ~/mango/result, so uncommitted mango iteration still works.
    mangowc-local = {
      url = "github:Ssnibles/mango";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    ytplay = {
      url = "github:Ssnibles/ytplay";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    helium = {
      url = "github:oxcl/nix-flake-helium-browser";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    tuxedo = {
      url = "github:webstonehq/tuxedo";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    pi-agent = {
      url = "github:lukasl-dev/pi.nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    devenv = {
      url = "github:cachix/devenv";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Required by devenv's generated container shell output, which
    # `nix flake check` evaluates.
    nix2container = {
      url = "github:nlewo/nix2container";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Same devenv container output. Removing this breaks container-shell.
    mk-shell-bin.url = "github:rrbutani/nix-mk-shell-bin";

    spicetify-nix = {
      url = "github:Gerg-L/spicetify-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Built against its own pinned nixpkgs on purpose. Following nixpkgs
    # changes the derivation and misses the upstream binary cache, so a rebuild
    # would compile the whole Rust tree. The cache is added in
    # modules/features/system/base.nix.
    #
    # Track `nightly`, not `main`. Upstream caches every push to main, but only
    # pins the stable and nightly channels, so main's builds are evicted and a
    # failed CI run leaves nothing to substitute. Either way means compiling
    # the whole Rust tree locally.
    sonora.url = "github:sonorahq/sonora/stable";

    # Declarative Flatpak manager. Adds services.flatpak.remotes/.packages on
    # top of NixOS' built-in module (which only provides `enable`).
    nix-flatpak.url = "github:gmodena/nix-flatpak/?ref=v0.7.0";

    sops-nix = {
      url = "github:Mic92/sops-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Minecraft Bedrock (Windows GDK build) on Linux, via Wine/Proton with
    # native Xbox sign-in. The flake exposes a single wrapped package.
    bedrock-on-linux = {
      url = "github:Wyze3306/BedrockOnLinux";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Helium extensions, keyed by the slug features.helium.extensions.packages
    # uses: every input named helium-ext-<slug> is loaded. Each input is the CRX
    # file itself, so `nix flake update` moves it and no hash is written down in
    # the modules. The id is the only part that identifies an extension.
    #
    # prodversion has to be present and recent: the store serves nothing to a
    # client it considers too old and answers with an empty file instead.
    # Helium's own updater leaves the field out, which is why the browser
    # cannot install these extensions by itself. Raise it if an update leaves
    # the CRX empty. An extension that is not on the store can point at any CRX
    # instead, as uBlock Origin does below.
    helium-ext-bitwarden = {
      url = "file+https://clients2.google.com/service/update2/crx?response=redirect&prodversion=158.0.0.0&acceptformat=crx2,crx3&x=id%3Dnngceckbapebfimnlniiiahkandclblb%26uc";
      flake = false;
    };
    helium-ext-darkreader = {
      url = "file+https://clients2.google.com/service/update2/crx?response=redirect&prodversion=158.0.0.0&acceptformat=crx2,crx3&x=id%3Deimadpbcbfnmbkopoojfekhnkhdbieeh%26uc";
      flake = false;
    };
    helium-ext-sponsorblock = {
      url = "file+https://clients2.google.com/service/update2/crx?response=redirect&prodversion=158.0.0.0&acceptformat=crx2,crx3&x=id%3Dmnjggcdmjocbbbhaepdhchncahnbgone%26uc";
      flake = false;
    };
    # Delisted from the Chrome Web Store during the Manifest V2 removal, so it
    # comes from the official GitHub release. This URL carries its version:
    # bump it to move to a newer uBlock Origin.
    helium-ext-ublock-origin = {
      url = "file+https://github.com/gorhill/uBlock/releases/download/1.77.4/uBlock0_1.77.4.chromium.crx";
      flake = false;
    };
    helium-vimium = {
      url = "file+https://clients2.google.com/service/update2/crx?response=redirect&prodversion=158.0.0.0&acceptformat=crx2,crx3&x=id%3Ddbepggeogbaibhgnhhndojpepiihcmeb%26uc";
      flake = false;
    };
  };

  outputs =
    inputs:
    inputs.flake-parts.lib.mkFlake { inherit inputs; } {
      imports = [
        inputs.devenv.flakeModule
        inputs.treefmt-nix.flakeModule
        inputs.pre-commit-hooks.flakeModule
        # Hosts live outside modules/ so import-tree never sees them.
        ./hosts/default.nix
        ./hosts/shared.nix
        (inputs.import-tree ./modules)
      ];
    };
}
