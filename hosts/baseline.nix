# Baseline features shared by every host.
# Features default to off in their own modules. This profile turns on the
# common desktop baseline; a host overrides a value with a plain assignment.
{ lib, ... }:
{
  features = {
    mangowc.enable = lib.mkDefault true;
    quickshell.enable = lib.mkDefault true;
    vicinae.enable = lib.mkDefault true;
    defaultApps.enable = lib.mkDefault true;

    helium = {
      enable = lib.mkDefault true;
      defaultBrowser = lib.mkDefault true;
    };

    kitty = {
      enable = lib.mkDefault true;
      defaultTerminal = lib.mkDefault true;
    };

    sonora.enable = lib.mkDefault true;
    beets.enable = lib.mkDefault true;
    frame.enable = lib.mkDefault true;
    sioyek.enable = lib.mkDefault true;

    communications.enable = lib.mkDefault true;
    contentCreation.enable = lib.mkDefault true;
    development.enable = lib.mkDefault true;
    media.enable = lib.mkDefault true;
    neovim.enable = lib.mkDefault true;
    yazi.enable = lib.mkDefault true;

    journalErrorNotify.enable = lib.mkDefault true;
    openssh.enable = lib.mkDefault true;

    piAgent = {
      enable = lib.mkDefault true;
      interactiveChoice = lib.mkDefault true;
      gitCheckpoint = lib.mkDefault true;
      protectedPaths = lib.mkDefault true;
      defaultProvider = lib.mkDefault "deepseek";
      defaultModel = lib.mkDefault "deepseek-flash";
      extensions = lib.mkDefault [ ../modules/features/apps/pi-agent/extensions/ntfy.ts ];
    };

    syncthing.enable = lib.mkDefault true;
    tailscale.enable = lib.mkDefault true;
    podmanVm.enable = lib.mkDefault true;
    bluetooth.enable = lib.mkDefault true;
    flatpak.enable = lib.mkDefault true;
  };
}
