# Secrets

Secrets are managed with [sops-nix](https://github.com/Mic92/sops-nix). The
module is already imported, but it does nothing until a secrets file and
`sops.secrets` entries exist.

## Setup

1. Collect the SSH host public key from every machine that should decrypt the
   secrets:

   ```bash
   cat /etc/ssh/ssh_host_ed25519_key.pub
   ```

2. Put the keys in `secrets/.sops.yaml` and uncomment the `creation_rules`
   block.

3. Create the secrets file:

   ```bash
   sops secrets/common.yaml
   ```

4. Point the module at the file. In `modules/features/system/sops.nix`:

   ```nix
   sops.defaultSopsFile = ../../../secrets/common.yaml;
   ```

5. Declare each secret before using it:

   ```nix
   sops.secrets.example = { };
   ```

6. Rebuild the host. The secret is decrypted at activation and exposed under
   `/run/secrets/example`.

## Adding a host

Add the new host public key to `secrets/.sops.yaml`, then re-encrypt the file:

```bash
sops updatekeys secrets/common.yaml
```

## What is committed

Encrypted `secrets/*.yaml` files are committed. Private keys and `*.age` files
are ignored by `.gitignore`.
