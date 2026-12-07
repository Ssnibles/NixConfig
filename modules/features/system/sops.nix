# Declarative secrets with sops-nix.
# Secrets live in secrets/common.yaml and are decrypted at activation. See
# secrets/README.md for the key setup.
{ inputs, ... }:
{
  flake.nixosModules.shared =
    { pkgs, config, ... }:
    {
      imports = [ inputs.sops-nix.nixosModules.sops ];

      sops = {
        defaultSopsFile = ../../../secrets/common.yaml;
        defaultSopsFormat = "yaml";

        # Shared age key kept in the password manager. Install it before the
        # first switch with secrets/install-key.sh.
        age.keyFile = "/var/lib/sops-nix/key.txt";

        # Extra identity. sops tries the host key as well as the shared key
        # when the host's public key is a recipient in .sops.yaml.
        age.sshKeyPaths = [ "/etc/ssh/ssh_host_ed25519_key" ];

        secrets = {
          ntfy_done_topic = {
            # The YAML key keeps the environment variable's spelling.
            key = "NTFY_DONE_TOPIC";
            owner = config.username;
            mode = "0400";
          };

          ntfy_done_token = {
            key = "NTFY_DONE_TOKEN";
            owner = config.username;
            mode = "0400";
          };

          ntfy_pi_token = {
            key = "NTFY_PI_TOKEN";
            owner = config.username;
            mode = "0400";
          };
        };
      };

      environment.systemPackages = [
        pkgs.age
        pkgs.sops
        pkgs.ssh-to-age
      ];
    };
}
