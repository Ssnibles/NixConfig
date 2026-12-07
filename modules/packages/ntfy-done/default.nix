_: {
  perSystem =
    { pkgs, ... }:
    {
      packages.ntfy-done = pkgs.writeShellApplication {
        name = "ntfy-done";
        runtimeInputs = [
          pkgs.coreutils
          pkgs.ntfy-sh
        ];
        text = builtins.readFile ./ntfy-done.sh;
      };
    };
}
