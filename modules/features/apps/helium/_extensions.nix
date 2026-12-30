# Pure Helium extension unpacking and patching.
{
  pkgs,
  lib,
  inputs,
}:
let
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
in
{
  inherit
    extensionCrx
    crxFor
    unpackCrx
    vimiumExtension
    vimiumSettings
    ;
}
