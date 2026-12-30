# Pure @placeholder@ template replacement helpers.
{ lib }:
{
  substitute =
    { replacements, file }:
    lib.replaceStrings (builtins.attrNames replacements) (builtins.attrValues replacements) (
      builtins.readFile file
    );
}
