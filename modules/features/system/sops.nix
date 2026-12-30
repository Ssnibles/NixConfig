# Declarative secrets with sops-nix.
# Secrets live in secrets/common.yaml and are decrypted at activation. See
# secrets/README.md for the key setup.
{ inputs, ... }:
{
  flake.nixosModules.shared =
    {
      pkgs,
      lib,
      config,
      ...
    }:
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

        # The YAML keys keep the environment variable spelling.
        secrets =
          lib.mapAttrs'
            (
              name: key:
              lib.nameValuePair name {
                inherit key;
                owner = config.username;
                mode = "0400";
              }
            )
            {
              ntfy_done_topic = "NTFY_DONE_TOPIC";
              ntfy_done_token = "NTFY_DONE_TOKEN";
              ntfy_pi_token = "NTFY_PI_TOKEN";
            };
      };

      environment.systemPackages = [
        pkgs.age
        pkgs.sops
        pkgs.ssh-to-age
      ];
    };
}
