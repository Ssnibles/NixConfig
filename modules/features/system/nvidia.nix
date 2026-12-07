# NVIDIA GPU setup. Hosts with an NVIDIA card enable features.nvidia.
_: {
  flake.nixosModules.shared =
    {
      pkgs,
      config,
      lib,
      ...
    }:
    let
      cfg = config.features.nvidia;
    in
    {
      options.features.nvidia.enable = lib.mkEnableOption "the NVIDIA proprietary driver";

      config = lib.mkIf cfg.enable {
        # Wayland only, so services.xserver stays off and the driver does not
        # load itself. Load the modules early for the compositor.
        boot.kernelModules = [
          "nvidia"
          "nvidia_modeset"
          "nvidia_uvm"
          "nvidia_drm"
        ];

        services.xserver.videoDrivers = [ "nvidia" ];

        hardware.nvidia = {
          open = false;
          modesetting.enable = true;
          branch = "latest";
          powerManagement.enable = true;
        };

        hardware.graphics.extraPackages = with pkgs; [
          nvidia-vaapi-driver
        ];

        # Wayland and VA-API environment for NVIDIA.
        environment.sessionVariables = {
          # Use the NVIDIA drivers for GLX and video decoding.
          __GLX_VENDOR_LIBRARY_NAME = "nvidia";
          LIBVA_DRIVER_NAME = "nvidia";
        };

        # NVIDIA's explicit-fence sync crashes WebKitGTK's DMA-BUF compositing,
        # or stalls it for a frame or more. Do not disable it for the session:
        # the compositor inherits that too, and Mango then flickers on fullscreen
        # direct scanout. The WebKit apps set __NV_DISABLE_EXPLICIT_SYNC in their
        # own wrapper (minecraft.nix, development.nix).
        #
        # Never set WEBKIT_DISABLE_COMPOSITING_MODE, which is pure CPU rendering,
        # nor WEBKIT_DISABLE_DMABUF_RENDERER=1 unless one app still crashes.
      };
    };
}
