# pokeget-rs is not in nixpkgs. The crates.io tarball carries the pokesprite
# sprites that the git checkout only pulls in as a submodule, so build from the
# published crate.
{
  perSystem =
    { pkgs, ... }:
    {
      packages.pokeget = pkgs.rustPlatform.buildRustPackage {
        pname = "pokeget";
        version = "1.6.7";

        src = pkgs.fetchCrate {
          pname = "pokeget";
          version = "1.6.7";
          hash = "sha256-goEVRYMbuw5mzhQGmksUwnZctfM9cj/2lusa92hgBRY=";
        };

        cargoHash = "sha256-EusvBjrtm7PAZ5exDUuCu2n300x1b1c9oks+T6cR2c8=";

        meta = with pkgs.lib; {
          description = "Display Pokemon sprites in the terminal";
          homepage = "https://github.com/talwat/pokeget-rs";
          license = licenses.mit;
          mainProgram = "pokeget";
        };
      };
    };
}
