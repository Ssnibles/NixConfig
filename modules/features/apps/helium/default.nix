# Helium browser.
# Helium is Chromium based. This module mirrors the Firefox setup where it can:
# performance flags, privacy policies, extensions from a locked list, a
# generated theme, a local startpage, and Vimium key mappings (see vimiumrc).
{ inputs, ... }:
{
  flake.nixosModules.shared =
    {
      pkgs,
      lib,
      config,
      ...
    }:
    let
      cfg = config.features.helium;

      render = import ./_render.nix { inherit lib; };

      home = config.users.users.${config.username}.home;

      # NVIDIA needs a different VA-API path. The AMD host keeps the Mesa
      # defaults, so every NVIDIA-only flag and the wrapper are gated here.
      isNvidia = config.features.nvidia.enable;

      # Chromium derives an unpacked extension's ID from its path, so every
      # --load-extension target sits at a fixed name under this directory. The
      # ID, and the settings stored against it, then survive a rebuild.
      extensionDir = "${home}/.config/helium/extensions";

      # The page files are live links, and colours.css is written by Hjem into
      # the same directory. The page itself is shared with Firefox.
      startpageDir = "${home}/.config/helium/startpage";
      startpageUrl = "file://${startpageDir}/index.html";

      # Hjem writes this to a fixed path, so a palette change does not give the
      # theme extension a new identity.
      themeManifest = render.themeManifest {
        active = config.theme.active;
        colours = config.theme.colours;
        isDark = config.theme.isDark;
      };

      flags = import ./_flags.nix { inherit lib; };
      inherit (flags) defaultFlags nvidiaFlags;

      extensions = import ./_extensions.nix { inherit pkgs lib inputs; };
      inherit (extensions)
        extensionCrx
        crxFor
        unpackCrx
        vimiumExtension
        ;

      extensionPackages = lib.optionalAttrs cfg.extensions.enable (
        lib.genAttrs cfg.extensions.packages (slug: unpackCrx slug (crxFor slug))
      );

      # Every entry is a fixed path under extensionDir, so neither the flag
      # list nor the extension IDs change when an extension is updated.
      loadedExtensions =
        lib.optional cfg.enableTheming "${extensionDir}/theme"
        ++ lib.mapAttrsToList (slug: _: "${extensionDir}/${slug}") extensionPackages
        ++ lib.optional cfg.vimium.enable "${extensionDir}/vimium";

      # Chromium keeps only the last --load-extension, so every unpacked
      # extension shares one comma separated value.
      extensionFlags = lib.optionals (loadedExtensions != [ ]) [
        "--load-extension=${lib.concatStringsSep "," loadedExtensions}"
      ];

      # Helium only accepts a local new tab page through --custom-ntp.
      startpageFlags = lib.optionals cfg.enableCustomStartpage [
        "--custom-ntp=${cfg.newTabPage}"
      ];

      effectiveFlags = defaultFlags ++ startpageFlags ++ extensionFlags ++ cfg.flags;

      # One shared browser build behind a tiny launcher. Overriding the package
      # with its flags re-runs the deb unpack and copies the whole 1.7 GB
      # browser into a fresh store path for every flag change; wrapping the
      # shared build costs a few kilobytes instead.
      heliumLauncher = pkgs.symlinkJoin {
        name = "helium-${cfg.package.version}";
        paths = [ cfg.package ];
        nativeBuildInputs = [ pkgs.makeWrapper ];
        postBuild = ''
          # lndir links every file, so the desktop entry needs a writable copy
          # before its Exec lines can point at this launcher. Without this the
          # menu entry would start the browser without any of the flags.
          rm "$out/share/applications/helium.desktop"
          cp ${cfg.package}/share/applications/helium.desktop "$out/share/applications/helium.desktop"
          chmod u+w "$out/share/applications/helium.desktop"
          substituteInPlace "$out/share/applications/helium.desktop" \
            --replace-fail ${lib.escapeShellArg "${cfg.package}/bin/helium"} "$out/bin/helium"

          wrapProgram "$out/bin/helium" \
            --add-flags ${lib.escapeShellArg (lib.concatStringsSep " " effectiveFlags)}
        '';
      };

      heliumNvidiaLauncher = pkgs.writeShellScriptBin "helium-nvidia" ''
        export LIBVA_DRIVER_NAME="''${LIBVA_DRIVER_NAME:-nvidia}"
        export NVD_BACKEND="''${NVD_BACKEND:-direct}"
        exec "${heliumLauncher}/bin/helium" ${lib.escapeShellArgs nvidiaFlags} "$@"
      '';

      # Startpage colours. The shared block keeps the page in step with the
      # browser chrome, which uses the theme manifest above.
      coloursCss = config.theme.cssVariables;

      defaultPolicies = import ./_policies.nix {
        inherit lib;
        inherit (cfg) enableCustomStartpage;
      };

      effectivePolicies = lib.recursiveUpdate defaultPolicies cfg.policies;

      policiesJson = builtins.toJSON effectivePolicies;

      # Files Hjem materialises in the home directory. The theme manifest is
      # copied rather than linked: Chromium will not load extension resources
      # that resolve outside the extension directory, so a symlinked manifest
      # is not safe even where it appears to work.
      managedFiles =
        lib.optionalAttrs cfg.enableTheming {
          ".config/helium/extensions/theme/manifest.json" = {
            type = "copy";
            source = pkgs.writeText "helium-theme-manifest.json" themeManifest;
          };
        }
        // lib.optionalAttrs cfg.enableCustomStartpage {
          ".config/helium/startpage/colours.css".text = coloursCss;
        };

      extensionTrees =
        extensionPackages // lib.optionalAttrs cfg.vimium.enable { vimium = vimiumExtension; };

      # Chromium derives an unpacked extension's ID from its path, so each tree
      # needs a fixed path to keep its ID, and with it the settings stored
      # against it. The tree cannot be a symlink or a set of symlinks either:
      # Chromium loads the manifest through them but refuses to serve runtime
      # resources that resolve outside the extension directory, which leaves
      # content scripts silently dead. So copy the files, and only when the
      # source path changes.
      owner = "${config.username}:${config.users.users.${config.username}.group}";

      syncScript = ''
        dir=${lib.escapeShellArg extensionDir}
        mkdir -p "$dir"
        chown ${lib.escapeShellArg owner} "$dir"

        sync_extension() {
          target="$dir/$1"
          marker="$dir/.$1.source"
          if [ "$(cat "$marker" 2>/dev/null)" = "$2" ] && [ -f "$target/manifest.json" ]; then
            return 0
          fi
          rm -rf "$target"
          cp -r "$2" "$target"
          chown -R ${lib.escapeShellArg owner} "$target"
          printf '%s\n' "$2" > "$marker"
          chown ${lib.escapeShellArg owner} "$marker"
        }

        ${lib.concatStrings (
          lib.mapAttrsToList (name: source: ''
            sync_extension ${lib.escapeShellArg name} ${lib.escapeShellArg "${source}"}
          '') extensionTrees
        )}
      '';

      # Dropping a slug or an input leaves its directory behind, so remove
      # anything in there that is no longer managed. Only directories holding a
      # manifest are touched, and this runs before the sync above repopulates
      # the rest.
      pruneScript = ''
        dir=${lib.escapeShellArg extensionDir}
        if [ -d "$dir" ]; then
          for entry in "$dir"/*; do
            [ -d "$entry" ] || continue
            [ -e "$entry/manifest.json" ] || continue
            name=$(basename "$entry")
            case " ${
              lib.concatStringsSep " " (lib.attrNames extensionTrees ++ lib.optional cfg.enableTheming "theme")
            } " in
              *" $name "*) ;;
              *)
                echo "helium: removing stale extension $entry" >&2
                rm -rf "$entry"
                ;;
            esac
          done
        fi
      '';
    in
    {
      options.features.helium = {
        enable = lib.mkEnableOption "Helium Browser";

        package = lib.mkOption {
          type = lib.types.package;
          default = inputs.helium.packages.${pkgs.stdenv.hostPlatform.system}.helium;
          defaultText = lib.literalExpression "inputs.helium.packages.\${pkgs.stdenv.hostPlatform.system}.helium";
          description = "The Helium package to use.";
        };

        defaultBrowser = lib.mkOption {
          type = lib.types.bool;
          default = true;
          description = "Set Helium as the default browser in xdg.mime and DEFAULT_BROWSER.";
        };

        enableTheming = lib.mkOption {
          type = lib.types.bool;
          default = true;
          description = ''
            Generate a Chromium theme extension from the active palette and
            load it with --load-extension. Theme-extension colours are applied
            literally, unlike the BrowserThemeColor policy, which runs the seed
            through Material You. The manifest is written to
            ~/.config/helium/extensions/theme so the extension keeps one ID.
          '';
        };

        enableCustomStartpage = lib.mkOption {
          type = lib.types.bool;
          default = true;
          description = ''
            Materialise the local themed startpage under
            ~/.config/helium/startpage and point the new-tab page (and home
            button) at it. The page files are live symlinks into the checkout
            while colours.css is generated from config.theme.cssVariables.
          '';
        };

        newTabPage = lib.mkOption {
          type = lib.types.str;
          default = startpageUrl;
          defaultText = "file:///home/<user>/.config/helium/startpage/index.html";
          description = ''
            URL used for the new-tab page (passed to --custom-ntp) and the home
            button. Only applied when enableCustomStartpage is true.
          '';
        };

        vimium = {
          enable = lib.mkOption {
            type = lib.types.bool;
            default = true;
            description = ''
              Load Vimium unpacked with the key mappings from vimiumrc baked in
              as its defaults. It cannot be force installed from the Chrome Web
              Store: Helium's update requests omit prodversion, so the store
              reports no update and the extension never downloads.
            '';
          };
        };

        flags = lib.mkOption {
          type = lib.types.listOf lib.types.str;
          default = [ ];
          example = [
            "--ozone-platform-hint=auto"
            "--enable-features=TouchpadOverscrollHistoryNavigation"
          ];
          description = ''
            Extra flags passed to the Helium launcher after the built-in ones.
            Chromium keeps the last value of a repeated switch, so a
            --enable-features entry here replaces the defaults.
          '';
        };

        policies = lib.mkOption {
          type = lib.types.attrs;
          default = { };
          example = lib.literalExpression ''
            {
              BrowserSignin = 0;
              PasswordManagerEnabled = false;
            }
          '';
          description = ''
            Chrome Enterprise policies deep-merged over the built-in defaults,
            written to /etc/chromium/policies/managed/helium-nixos.json and
            /etc/helium/policies/managed/helium-nixos.json.
          '';
        };

        extensions = {
          enable = lib.mkOption {
            type = lib.types.bool;
            default = true;
            description = ''
              Unpack and load the declared Chrome Web Store extensions. Force
              installing them through the ExtensionSettings policy does not
              work with Helium's updater. `nix flake update` refreshes them.
            '';
          };

          packages = lib.mkOption {
            type = lib.types.listOf lib.types.str;
            default = builtins.attrNames extensionCrx;
            defaultText = lib.literalMD "every `helium-ext-*` input in `flake.nix`";
            description = ''
              Slugs to load. The default is every extension declared in
              flake.nix as a helium-ext-<slug> CRX input, so adding one there is
              enough; set this explicitly to leave one out. uBlock Origin is
              not one of them: Helium bundles its own build, and a second copy
              filters every request twice.
            '';
          };
        };
      };

      config = lib.mkMerge [
        (lib.mkIf cfg.enable {
          environment.systemPackages = [ heliumLauncher ] ++ lib.optional isNvidia heliumNvidiaLauncher;

          environment.etc = {
            "chromium/policies/managed/helium-nixos.json".text = policiesJson;
            "helium/policies/managed/helium-nixos.json".text = policiesJson;
          };

          hjem.users."${config.username}" = {
            files = managedFiles;
          };

          system.activationScripts.heliumExtensionsPrune.text = pruneScript;
          system.activationScripts.heliumExtensionsSync.text = syncScript;
        })

        # The page files are live links; colours.css is managed above.
        (lib.mkIf (cfg.enable && cfg.enableCustomStartpage) {
          nixos.liveLinks.heliumStartpage = {
            source = "${config.nixos.configRepo}/modules/features/apps/startpage";
            target = ".config/helium/startpage";
            contents = true;
          };
        })
      ];
    };
}
