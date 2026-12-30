# Pure Helium feature flag lists.
{ lib }:
let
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
in
{
  inherit defaultFlags nvidiaFlags;
}
