# Baseline features shared by every host.
# Features default to off in their own modules. This profile turns on the
# common desktop baseline; a host overrides a value with a plain assignment.
{ lib, ... }:
{
  features = {
    mangowc.enable = lib.mkDefault true;
    quickshell.enable = lib.mkDefault true;
    vicinae.enable = lib.mkDefault true;
    default-apps.enable = lib.mkDefault true;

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

    pi-agent = {
      enable = lib.mkDefault true;
      interactiveChoice = lib.mkDefault true;
      gitCheckpoint = lib.mkDefault true;
      protectedPaths = lib.mkDefault true;
      defaultProvider = lib.mkDefault "deepseek";
      defaultModel = lib.mkDefault "deepseek-flash";
      extensions = lib.mkDefault [ ../modules/features/apps/pi-agent/extensions/ntfy.ts ];
      skills = lib.mkDefault [ ../modules/features/apps/pi-agent/skills/ntfy ];
    };

    syncthing.enable = lib.mkDefault true;
    tailscale.enable = lib.mkDefault true;
    podman-vm.enable = lib.mkDefault true;
    bluetooth.enable = lib.mkDefault true;
    flatpak.enable = lib.mkDefault true;
  };
}
