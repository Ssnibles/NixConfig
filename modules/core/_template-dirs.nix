# Language template directories.
# A template is a directory under templates/ with an .envrc. The directory name
# is the shell name.
{ lib }:
let
  root = ../../templates;
in
{
  inherit root;

  names = builtins.attrNames (
    lib.filterAttrs (
      name: type:
      type == "directory" && !(lib.hasPrefix "_" name) && builtins.pathExists (root + "/${name}/.envrc")
    ) (builtins.readDir root)
  );
}
