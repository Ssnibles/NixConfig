_: {
  perSystem =
    { pkgs, ... }:
    {
      packages.jm21-debloat = pkgs.writeShellApplication {
        name = "jm21-debloat";
        runtimeInputs = [
          pkgs.android-tools
          pkgs.coreutils
          pkgs.gnugrep
        ];
        text = builtins.readFile ./jm21-debloat.sh;
      };
    };
}
