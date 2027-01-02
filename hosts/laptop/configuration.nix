# Laptop host settings for the HP EliteBook 865 G9.
# Power profiles, Wi-Fi workarounds, and DFU rules. Hardware comes from
# _hardware-generated.nix.
{
  pkgs,
  lib,
  ...
}:
let
  # Working WCN6855 amss.bin from linux-firmware 20261124 (3.6510.41).
  wcn6855Amss = pkgs.fetchurl {
    url = "https://gitlab.com/kernel-firmware/linux-firmware/-/raw/20261124/ath11k/WCN6855/hw2.0/amss.bin";
    hash = "sha256-4Ssj3cS40tKhCmUaXW/c0A9g/K6ITSz12tF2JyEfzf0=";
  };
in
{
  nixos.hostRole = "laptop";

  features = {
    mangowc.local = true;
    shikane.enable = true;
    wramp.enable = true;
  };

  # mkForce is needed because _hardware-generated.nix also sets options.
  # List options are joined, so the old fmask and dmask values conflicted.
  fileSystems."/boot" = {
    fsType = "vfat";
    options = lib.mkForce [
      "fmask=0077"
      "dmask=0077"
      "nodev"
      "nosuid"
      "noexec"
    ];
  };

  # nowatchdog does not stop hardware watchdogs. sp5100_tco loads and then
  # logs watchdog errors on every reboot, so block it.
  boot.blacklistedKernelModules = [ "sp5100_tco" ];

  # Load the AMD GPU early for a clean handoff to the compositor.
  hardware.amdgpu.initrd.enable = true;

  # Disable panel self refresh and panel replay, which cause flicker on an
  # external screen. Active P-state gives the Ryzen APU better power scaling.
  boot.kernelParams = [
    "amdgpu.dcdebugmask=0x40410"
    "amd_pstate=active"
    "pcie_aspm.policy=powersupersave"
  ];

  # If the panel goes white after a display reconfiguration, add
  # "amdgpu.sg_display=0". If the touchpad is not detected, add the
  # "synaptics_usb" kernel module. Both appear in the 845 G9 module in
  # nixos-hardware and may apply to the 865 G9.

  swapDevices = [
    {
      device = "/swapfile";
      size = 8192;
    }
  ];

  # Hibernation is not enabled yet. It needs the physical offset of
  # /swapfile, which must be read on the running laptop:
  #   sudo filefrag -v /swapfile | awk 'NR==4 {print $4}'
  # Then uncomment the lines below and rebuild. Do not set resumeDevice
  # without the offset, or the machine may write an image it cannot resume.
  # boot.resumeDevice = "/dev/disk/by-uuid/b58b4a43-9a29-463d-944d-fc52976d110c";
  # boot.kernelParams = [ "resume_offset=NNNNNNN" ];

  # Keep the Bluetooth radio off at boot to save battery.
  hardware.bluetooth.powerOnBoot = false;

  # linux-firmware 20261224's WCN6855 amss.bin 3.6510.45 fails MHI startup
  # with -110. Override hw2.1 directly because it links to hw2.0 in the
  # package; power off fully after switching or the card stays wedged.
  hardware.firmware = lib.mkBefore [
    (pkgs.runCommand "wcn6855-hw2.1-amss-3.6510.41" { } ''
      install -Dm444 ${wcn6855Amss} $out/lib/firmware/ath11k/WCN6855/hw2.1/amss.bin
    '')
  ];

  services = {
    tlp = {
      enable = true;
      settings = {
        CPU_BOOST_ON_AC = 1;
        CPU_BOOST_ON_BAT = 0;
        CPU_SCALING_GOVERNOR_ON_AC = "performance";
        CPU_SCALING_GOVERNOR_ON_BAT = "powersave";
        CPU_ENERGY_PERF_POLICY_ON_AC = "performance";
        CPU_ENERGY_PERF_POLICY_ON_BAT = "power";
        CPU_MAX_PERF_ON_BAT = 70;
        WIFI_PWR_ON_AC = "off";
        WIFI_PWR_ON_BAT = "off";
        USB_AUTOSUSPEND = 1;
        AHCI_RUNTIME_PM_ON_BAT = "auto";
        RUNTIME_PM_ON_BAT = "auto";
        RUNTIME_PM_ON_AC = "auto";
        PCIE_ASPM_ON_AC = "performance";
        PCIE_ASPM_ON_BAT = "powersupersave";
        AMDGPU_ABM_LEVEL_ON_BAT = 3;
        SOUND_POWER_SAVE_ON_BAT = 1;
        SOUND_POWER_SAVE_CONTROLLER = "Y";
      };
    };

    udev = {
      packages = [ pkgs.openocd ];
      # Rules for DFU devices and Meshtastic hardware.
      extraRules = ''
        SUBSYSTEM=="tty", ATTRS{idVendor}=="10c4", ATTRS{idProduct}=="ea60", MODE="0666", GROUP="dialout"
        SUBSYSTEM=="usb", ATTRS{idVendor}=="303a", ATTRS{idProduct}=="1001", MODE="0666", GROUP="dialout"
        ATTRS{idVendor}=="0403", ATTRS{idProduct}=="6010", MODE="0666", GROUP="plugdev"
        ATTRS{idVendor}=="0403", ATTRS{idProduct}=="6014", MODE="0666", GROUP="plugdev"
      '';
    };
  };

  environment.systemPackages = with pkgs; [
    openocd
  ];

  system.stateVersion = "26.05";
}
