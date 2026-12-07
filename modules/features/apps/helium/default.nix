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

      inherit (config.theme.colours)
        bg
        bgRaised
        fg
        fgMid
        fgDim
        accent
        ;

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

      # Chromium has no userChrome.css. A theme extension applies the palette
      # directly and avoids Material You colour derivation.
      hexToRgb =
        hex:
        let
          h = lib.removePrefix "#" hex;
          byte = i: lib.fromHexString (builtins.substring i 2 h);
        in
        [
          (byte 0)
          (byte 2)
          (byte 4)
        ];

      bgRgb = hexToRgb bg;

      # The palette has light and dark schemes, so the polarity is measured
      # rather than assumed.
      isDarkTheme =
        (
          0.299 * (builtins.elemAt bgRgb 0)
          + 0.587 * (builtins.elemAt bgRgb 1)
          + 0.114 * (builtins.elemAt bgRgb 2)
        ) < 128;

      # Hjem writes this to a fixed path, so a palette change does not give the
      # theme extension a new identity.
      themeManifest = builtins.toJSON {
        manifest_version = 3;
        name = "NixConfig ${config.theme.active}";
        version = "1.0";
        theme = {
          colors = {
            frame = bgRgb;
            frame_inactive = bgRgb;
            frame_incognito = bgRgb;
            frame_incognito_inactive = bgRgb;
            toolbar = bgRgb;
            tab_text = hexToRgb fg;
            tab_background_text = hexToRgb fgMid;
            tab_background_text_inactive = hexToRgb fgDim;
            bookmark_text = hexToRgb fg;
            toolbar_text = hexToRgb fg;
            toolbar_button_icon = hexToRgb fg;
            omnibox_background = hexToRgb bgRaised;
            omnibox_text = hexToRgb fg;
            ntp_background = hexToRgb bg;
            ntp_text = hexToRgb fg;
            ntp_link = hexToRgb accent;
          };
          properties.color_scheme = if isDarkTheme then "dark" else "light";
        };
      };

      # Chromium keeps the last value of a repeated switch, so a user flag can
      # replace --enable-features outright. Add features to the lists below
      # instead of passing a second switch.
      featureFlags = enabled: disabled: [
        "--enable-features=${lib.concatStringsSep "," enabled}"
        "--disable-features=${lib.concatStringsSep "," disabled}"
      ];

      enabledFeatures = [
        "TouchpadOverscrollHistoryNavigation"
        # VA-API video decode and encode.
        "VaapiVideoDecoder"
        "VaapiVideoEncodeAccelerator"
        "OverlayScrollbar"
      ];

      disabledFeatures = [
        # Remove features we do not use.
        "Translate"
        "OptimizationHints"
        "OptimizationGuideModelDownloading"
        "MediaRouter"
        "GlobalMediaControls"
        "ChromeWhatsNewUI"
        "ChromeLabs"
        "PrivacySandboxSettings4"
        "InterestFeedContentSuggestions"
        "AutofillServerCommunication"
      ];

      # The upstream wrapper already adds --ozone-platform-hint=auto when a
      # Wayland session is detected, so it is not repeated here.
      commonFlags = [
        # Disable cosmetic animations.
        "--force-prefers-reduced-motion"

        # Less network work at startup.
        "--dns-prefetch-disable"
        "--disable-preconnect"
        "--no-pings"
        "--no-default-browser-check"
        "--no-first-run"

        # Keep the disk cache small.
        "--disk-cache-size=52428800"
      ];

      gpuFlags = [
        "--ignore-gpu-blocklist"
        "--enable-gpu-rasterization"
        "--enable-zero-copy"
        "--enable-accelerated-video-decode"
      ];

      defaultFlags = featureFlags enabledFeatures disabledFeatures ++ gpuFlags ++ commonFlags;

      # NVIDIA path. Keep it out of the default launcher so external link
      # opens keep the Mesa flags that already hand off cleanly.
      nvidiaEnabledFeatures = enabledFeatures ++ [
        "AcceleratedVideoDecodeLinuxGL"
        "VaapiOnNvidiaGPUs"
      ];

      nvidiaDisabledFeatures = disabledFeatures ++ [
        # Zero-copy is unreliable with NVIDIA's VA-API driver.
        "AcceleratedVideoDecodeLinuxZeroCopyGL"
      ];

      nvidiaFlags =
        gpuFlags
        ++ featureFlags nvidiaEnabledFeatures nvidiaDisabledFeatures
        ++ [
          # ANGLE's GL backend is required for the NVIDIA VA-API path.
          "--ozone-platform=wayland"
          "--use-gl=angle"
          "--use-angle=gl"
          # Must come after the --enable-zero-copy above.
          "--disable-zero-copy"
        ]
        ++ commonFlags;

      # Chrome Web Store downloads are addressed by extension ID. prodversion
      # matters: the store serves nothing to a client it thinks is too old and
      # answers with an empty 204, and Helium's own updater omits the field,
      # which is why nothing force installed through ExtensionSettings ever
      # arrives. Each CRX is a flake input, so `nix flake update` moves it and
      # no hash is written down here.
      #
      # Every input named helium-ext-<slug> is one extension, so adding an
      # extension is a single input in flake.nix and nothing else. The browser
      # flake is called `helium` and does not match the prefix.
      extensionCrx = lib.mapAttrs' (
        name: crx: lib.nameValuePair (lib.removePrefix "helium-ext-" name) crx
      ) (lib.filterAttrs (name: _: lib.hasPrefix "helium-ext-" name) inputs);

      crxFor =
        slug:
        extensionCrx.${slug}
          or (throw "features.helium.extensions.packages: no extension named '${slug}' (add a helium-ext-${slug} input to flake.nix)");

      # Chromium reports an unpacked extension loaded with --load-extension as
      # newly installed on every start, so an install page turns into a tab on
      # every launch. Dark Reader's opens darkreader.org/help, which asks for
      # donations. Removing the call leaves the surrounding if block valid.
      extensionPatches = {
        darkreader = ''
          substituteInPlace $out/background/index.js \
            --replace-fail 'chrome.tabs.create({url: getHelpURL()});' ';'
        '';

        # Replace Vimium's defaults, so the mappings apply without a settings
        # restore. Anything changed in vimium://options is stored separately
        # and still takes precedence.
        vimium = ''
          cat >> $out/lib/settings.js <<'VIMIUM_DEFAULTS'
          Object.assign(defaultOptions, ${builtins.toJSON vimiumSettings});
          VIMIUM_DEFAULTS
        '';
      };

      # Chromium caches an extension's service worker script against its URL and
      # never revalidates it, and it re-reads `background.service_worker` only
      # when the manifest version changes. A changed worker therefore needs both
      # a new URL and a new version: with only the URL changed, the stored
      # registration keeps pointing at the old file, the worker never starts
      # (DidStartWorkerFail 18), and everything that talks to the background dies.
      #
      # One build number drives both, so they always move together and can never
      # disagree. It is the top 16 bits of the tree hash, which is exactly the
      # range a version component allows. Unpacked extensions accept the number
      # going down as well as up, so no ordering is needed. The whole tree is
      # hashed because the worker's module graph is cached with it, and the
      # worker keeps its directory so relative imports still resolve.
      hashServiceWorker = ''
        worker=$(jq -r '.background.service_worker // empty' $out/manifest.json)
        if [ -n "$worker" ]; then
          tree_hash=$(cd $out && find . -type f -print0 | sort -z \
            | xargs -0 sha256sum | sha256sum)
          build=$(( 0x''${tree_hash:0:4} ))
          version=$(jq -r '.version' $out/manifest.json | cut -d. -f1-3)
          target="''${worker%.js}.$build.js"
          mv "$out/$worker" "$out/$target"
          jq --arg worker "$target" --arg version "$version.$build" \
            '.background.service_worker = $worker | .version = $version' \
            $out/manifest.json > manifest.json
          mv manifest.json $out/manifest.json
        fi
      '';

      # A CRX3 file is the "Cr24" magic, a version, a 4 byte header length,
      # then the zip payload.
      unpackCrx =
        name: crx:
        pkgs.runCommandLocal "helium-extension-${name}"
          {
            nativeBuildInputs = [
              pkgs.unzip
              pkgs.jq
            ];
          }
          ''
            if [ ! -s ${crx} ]; then
              echo "features.helium: the ${name} CRX is empty; the store answered 204," >&2
              echo "so raise prodversion in the input URL in flake.nix" >&2
              exit 1
            fi

            offset=$((12 + $(od -An -tu4 -j8 -N4 ${crx})))
            tail -c +$((offset + 1)) ${crx} > payload.zip
            unzip -q payload.zip -d $out
            rm -rf $out/_metadata

            # An unpacked copy must not keep pointing at the store update URL.
            jq 'del(.update_url)' $out/manifest.json > manifest.json
            mv manifest.json $out/manifest.json

            ${extensionPatches.${name} or ""}
            ${hashServiceWorker}
          '';

      extensionPackages = lib.optionalAttrs cfg.extensions.enable (
        lib.genAttrs cfg.extensions.packages (slug: unpackCrx slug (crxFor slug))
      );

      vimiumSettings = {
        keyMappings = builtins.readFile ./vimiumrc;
        searchEngines = ''
          d: https://duckduckgo.com/?q=%s DuckDuckGo
          ddg: https://duckduckgo.com/?q=%s DuckDuckGo
        '';
        searchUrl = "https://duckduckgo.com/?q=";
        # New tabs Vimium opens should land on the custom startpage.
        newTabDestination = "browserNewTabPage";
      };

      # Vimium carries the mappings from vimiumrc as defaults (see
      # extensionPatches above), so it unpacks like any other extension.
      vimiumExtension = unpackCrx "vimium" inputs.helium-vimium;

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
      coloursCss = ''
        ${config.theme.cssVariables}
        /* Chromium paints form controls and overlay scrollbars from this, not
           from the palette. */
        :root {
          color-scheme: ${if isDarkTheme then "dark" else "light"};
        }
      '';

      # Enterprise policies. Unknown keys are ignored by Chromium. The home
      # button uses the same page as --custom-ntp.
      startupPolicies = lib.optionalAttrs cfg.enableCustomStartpage {
        HomepageIsNewTabPage = true;
        ShowHomeButton = true;
      };

      defaultPolicies = {
        # Startup.
        RestoreOnStartup = 1; # Restore the last session.
        DefaultBrowserSettingEnabled = false;

        # Search.
        DefaultSearchProviderEnabled = true;
        DefaultSearchProviderName = "DuckDuckGo";
        DefaultSearchProviderKeyword = "ddg";
        DefaultSearchProviderSearchURL = "https://duckduckgo.com/?q={searchTerms}";
        DefaultSearchProviderIconURL = "https://duckduckgo.com/favicon.ico";
        DefaultSearchProviderEncodings = [ "UTF-8" ];
        SearchSuggestEnabled = false;

        # Telemetry and experiments.
        MetricsReportingEnabled = false;
        ChromeVariations = 2; # Disable all variations.
        UserFeedbackAllowed = false;
        CloudReportingEnabled = false;
        SafeBrowsingExtendedReportingEnabled = false;
        UrlKeyedAnonymizedDataCollectionEnabled = false;
        PromotionalTabsEnabled = false;
        BackgroundModeEnabled = false;
        BrowserSignin = 0; # Disable sign in.
        SyncDisabled = true;
        # Keep local Safe Browsing, but skip remote checks.
        SafeBrowsingProtectionLevel = 1;
        HideWebStoreIcon = true;

        # Memory and background work. Memory Saver discards idle tabs and
        # reloads them on return, which is the largest saving with a restored
        # session. Cast is disabled as a feature above, so drop it here too.
        HighEfficiencyModeEnabled = true;
        EnableMediaRouter = false;

        # Network and privacy.
        NetworkPredictionOptions = 2; # Never prefetch.
        DnsOverHttpsMode = "off";
        BuiltInDnsClientEnabled = false;
        DNSInterceptionChecksEnabled = false;
        BlockThirdPartyCookies = true;
        PrivacySandboxAdTopicsEnabled = false;
        PrivacySandboxSiteEnabledAdsEnabled = false;
        PrivacySandboxAdMeasurementEnabled = false;
        PrivacySandboxPromptEnabled = false;
        PrivacySandboxRelatedWebsiteSetsEnabled = false;

        # Bitwarden handles passwords and autofill.
        PasswordManagerEnabled = false;
        AutofillAddressEnabled = false;
        AutofillCreditCardEnabled = false;

        # Ask by default. Blocking (2) refuses the request without a prompt,
        # which breaks sites that save files through the File System Access
        # API: the write is denied and the download never starts. Firefox has
        # no such API, falls back to a plain download, and works.
        DefaultNotificationsSetting = 1;
        DefaultGeolocationSetting = 1;
        DefaultSensorsSetting = 1;
        DefaultSerialGuardSetting = 1;
        DefaultWebBluetoothGuardSetting = 1;
        DefaultWebUsbGuardSetting = 1;
        DefaultClipboardSetting = 1;
        DefaultFileSystemReadGuardSetting = 1;
        DefaultFileSystemWriteGuardSetting = 1;
        DefaultLocalFontsSetting = 1;
        DefaultWindowManagementSetting = 1;
        AutoplayAllowed = false;

        # Security.
        HttpsOnlyMode = "force_enabled";
        PromptForDownloadLocation = true;
        DeveloperToolsAvailability = 0; # Allow DevTools.
      };

      effectivePolicies = lib.foldl' lib.recursiveUpdate { } [
        defaultPolicies
        startupPolicies
        cfg.policies
      ];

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
