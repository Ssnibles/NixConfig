# Declarative secrets with sops-nix.
# The module is always imported, but it does nothing until a secrets file and
# sops.secrets entries are added. See secrets/README.md.
{ inputs, ... }:
{
  flake.nixosModules.shared =
    { pkgs, ... }:
    {
      imports = [ inputs.sops-nix.nixosModules.sops ];

      # Each host decrypts with its SSH host key. Add every host public key as a
      # recipient in secrets/.sops.yaml.
      sops.age.sshKeyPaths = [ "/etc/ssh/ssh_host_ed25519_key" ];

      environment.systemPackages = [
        pkgs.age
        pkgs.sops
      ];
    };
}
