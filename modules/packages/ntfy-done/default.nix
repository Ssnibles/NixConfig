_: {
  perSystem =
    { pkgs, ... }:
    {
      packages.ntfy-done = pkgs.writeShellApplication {
        name = "ntfy-done";
        runtimeInputs = [
          pkgs.coreutils
          pkgs.curl
        ];
        text = builtins.readFile ./ntfy-done.sh;
      };
    };
}
