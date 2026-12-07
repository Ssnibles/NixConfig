# Flake templates.
# Each language template is a thin wrapper around the project builder. The list
# comes from _template-dirs.nix, so adding a shell template is adding a
# directory. The generic dendritic template is registered separately.
{ lib, ... }:
let
  templates = import ./_template-dirs.nix { inherit lib; };
in
{
  flake.templates =
    lib.genAttrs templates.names (name: {
      path = templates.root + "/${name}";
      description = "A project using the NixConfig ${name} shell";
      welcomeText = ''
        # ${name}

        This project uses the NixConfig `${name}` development shell.

        ```bash
        direnv allow
        nix develop
        ```
      '';
    })
    // {
      generic = {
        path = templates.root + "/generic";
        description = "A generic dendritic flake using patterns I enjoy";
      };
    };
}
