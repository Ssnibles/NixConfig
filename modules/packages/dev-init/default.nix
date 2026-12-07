# dev-init scaffolder.
# The list of shells and their descriptions comes from the shell.nix files in
# templates/ at build time. Adding a template therefore adds it to dev-init
# with no Python change.
{ lib, ... }:
{
  perSystem =
    {
      pkgs,
      ...
    }:
    let
      templates = import ../../core/_template-dirs.nix { inherit lib; };
      shells = lib.genAttrs templates.names (
        name: import (templates.root + "/${name}/shell.nix") { inherit pkgs; }
      );

      shellsJson = pkgs.writeText "dev-init-shells.json" (
        builtins.toJSON (
          lib.mapAttrs (
            _: shell:
            let
              meta = shell.meta or { };
            in
            {
              description = meta.description or null;
              run = meta.firstCommand or null;
            }
          ) shells
        )
      );
    in
    {
      packages.dev-init = pkgs.stdenvNoCC.mkDerivation {
        pname = "dev-init";
        version = "0.5.0";

        src = ./.;

        dontConfigure = true;
        dontBuild = true;

        installPhase = ''
          runHook preInstall

          install -Dm755 dev-init.py $out/bin/dev-init
          substituteInPlace $out/bin/dev-init \
            --replace-fail "#!/usr/bin/env python3" "#!${pkgs.python3}/bin/python3"

          install -Dm644 ${shellsJson} $out/share/dev-init/shells.json

          runHook postInstall
        '';

        meta = {
          description = "Scaffold a project from one of the NixConfig development shell templates";
          license = lib.licenses.mit;
          mainProgram = "dev-init";
        };
      };
    };
}
