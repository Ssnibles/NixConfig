# Pure Firefox preference and extension rendering.
{ lib }:
let
  extensionCatalogue = {
    "uBlock0@raymondhill.net" =
      "https://addons.mozilla.org/firefox/downloads/latest/ublock-origin/latest.xpi";
    "{3c078156-979c-498b-8990-85f7987dd929}" =
      "https://addons.mozilla.org/firefox/downloads/latest/sidebery/latest.xpi";
    "{446900e4-71c2-419f-a6a7-df9c091e268b}" =
      "https://addons.mozilla.org/firefox/downloads/latest/bitwarden-password-manager/latest.xpi";
    "addon@darkreader.org" =
      "https://addons.mozilla.org/firefox/downloads/latest/darkreader/latest.xpi";
    "sponsorBlocker@ajay.app" =
      "https://addons.mozilla.org/firefox/downloads/latest/sponsorblock/latest.xpi";
    "tridactyl.vim.betas.nonewtab@cmcaine.co.uk" =
      "https://tridactyl.cmcaine.co.uk/betas/nonewtab/tridactyl_no_new_tab_beta-latest.xpi";
  };

  extensionAliases = {
    "ublock-origin" = "uBlock0@raymondhill.net";
    "ublock" = "uBlock0@raymondhill.net";
    "sidebery" = "{3c078156-979c-498b-8990-85f7987dd929}";
    "bitwarden" = "{446900e4-71c2-419f-a6a7-df9c091e268b}";
    "darkreader" = "addon@darkreader.org";
    "sponsorblock" = "sponsorBlocker@ajay.app";
    "tridactyl" = "tridactyl.vim.betas.nonewtab@cmcaine.co.uk";
    "tridactyl-vim" = "tridactyl.vim.betas.nonewtab@cmcaine.co.uk";
    "tridactyl.vim@cmcaine.co.uk" = "tridactyl.vim.betas.nonewtab@cmcaine.co.uk";
  };

  knownExtensions =
    lib.mapAttrs' (id: url: lib.nameValuePair id { inherit id url; }) extensionCatalogue
    // lib.mapAttrs' (
      alias: id:
      lib.nameValuePair alias {
        inherit id;
        url = extensionCatalogue.${id};
      }
    ) extensionAliases;

  toJsValue =
    val:
    if builtins.isBool val then
      (if val then "true" else "false")
    else if builtins.isInt val then
      toString val
    else if builtins.isString val then
      ''"${val}"''
    else
      ''"${toString val}"'';
in
{
  renderUserJs =
    settings:
    lib.concatStringsSep "\n" (
      lib.mapAttrsToList (name: value: ''user_pref("${name}", ${toJsValue value});'') settings
    );

  extensionSettings =
    {
      enabled,
      packages,
      extraSettings,
      customNewTabXpi,
      pinnedUnloadXpi,
    }:
    (
      if enabled then
        lib.foldl' (
          acc: extName:
          let
            extInfo =
              knownExtensions.${extName} or {
                id = extName;
                url = "https://addons.mozilla.org/firefox/downloads/latest/${extName}/latest.xpi";
              };
          in
          acc
          // {
            "${extInfo.id}" = {
              install_url = extInfo.url;
              installation_mode = "force_installed";
            };
          }
        ) extraSettings packages
      else
        extraSettings
    )
    // {
      "custom-newtab@nixconfig.local" = {
        install_url = "file://${customNewTabXpi}";
        installation_mode = "force_installed";
      };
      "pinned-unload@nixconfig.local" = {
        install_url = "file://${pinnedUnloadXpi}";
        installation_mode = "force_installed";
      };
      # Block the normal Tridactyl build so it cannot replace the new tab.
      "tridactyl.vim@cmcaine.co.uk" = {
        installation_mode = "blocked";
      };
    };
}
