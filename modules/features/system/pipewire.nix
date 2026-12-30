# PipeWire audio, including the AutoEq equaliser sinks. The curve follows the
# output device automatically; see docs/wiki/media-audio.md.
_: {
  flake.nixosModules.shared =
    {
      pkgs,
      lib,
      ...
    }:
    let
      # AutoEq parametric EQ curves. PipeWire's param_eq filter reads this
      # format, preamp included, so no extra packages are needed. Replace the
      # text to change a curve; every value comes from the AutoEq results.
      #
      # `match` is tested against the output device, which is why the Aria 2
      # profile matches the Dawn Pro DAC rather than the IEMs themselves.
      profiles = import ./pipewire/_profiles.nix { inherit pkgs; };

      render = import ./pipewire/_render.nix { inherit pkgs lib profiles; };
      inherit (render) autoEqLua eqScript;
    in
    {
      environment.systemPackages = with pkgs; [
        pavucontrol

        (writeShellScriptBin "pipewire-eq" eqScript)
      ];

      services.pulseaudio.enable = false;
      security.rtkit.enable = true;

      services.pipewire = {
        enable = true;
        alsa.enable = true;
        pulse.enable = true;

        extraConfig.pipewire."99-eq" = {
          "context.modules" = render.chainModules;
        };

        wireplumber.extraScripts."auto-eq.lua" = autoEqLua;
        wireplumber.extraConfig."99-auto-eq" = {
          "wireplumber.components" = [
            {
              name = "auto-eq.lua";
              type = "script/lua";
              provides = "auto-eq";
            }
          ];
          "wireplumber.profiles".main."auto-eq" = "required";
        };
      };
    };
}
