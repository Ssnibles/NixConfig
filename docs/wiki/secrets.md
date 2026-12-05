# Declarative Secrets: sops-nix

Values live encrypted in `secrets/common.yaml`. sops-nix decrypts them during
activation and writes each one to `/run/secrets/<name>`, readable only by its
owner. The encrypted file is committed, so plaintext never enters git or the
Nix store.

| Piece | Location |
| :--- | :--- |
| Recipients and path rules | `.sops.yaml` |
| Encrypted values | `secrets/common.yaml` |
| Declared secrets and owners | `modules/features/system/sops.nix` |
| Shared age private key | `/var/lib/sops-nix/key.txt`, root only |
| Decrypted values | `/run/secrets/` |

## Recipients

`.sops.yaml` lists the shared age key and the desktop host key. A host SSH key
can be added as an extra recipient: convert it with
`nix run nixpkgs#ssh-to-age -- -i /etc/ssh/ssh_host_ed25519_key.pub`, add the
result to `.sops.yaml`, then run `sops updatekeys secrets/common.yaml`.

This does not remove the need for `/var/lib/sops-nix/key.txt`. `sops.age.keyFile`
is set, and sops-nix refuses to run while that file is missing.

## First setup on a host

Install the shared key from the password manager:

```bash
sudo secrets/install-key.sh path/to/keys.txt
```

Or paste it with `sudo secrets/install-key.sh` and end with Ctrl-D. The script
rejects anything without an `AGE-SECRET-KEY-1` line, so the `age1...` public
recipient is not a valid input.

`install.sh --sops-key <path>` does this during a fresh install.

## Verify the key

Run these on the host before the first switch or reboot. The first command must
print the `shared` recipient from `.sops.yaml`; the second must print `ok`.

```bash
sudo age-keygen -y /var/lib/sops-nix/key.txt
sudo sh -c 'SOPS_AGE_KEY_FILE=/var/lib/sops-nix/key.txt sops -d secrets/common.yaml >/dev/null && echo ok'
```

Do not skip this. Activation runs `sops-install-secrets`, and a missing or wrong
key fails it. A failure in the initrd can stop activation before it creates
`/run/current-system`, and the boot then fails with `Switch root target contains
no usable init`. That message looks like a broken generation, but the usual cause
is a missing key.

## Edit a secret

```bash
sops secrets/common.yaml
```

sops reads `~/.config/sops/age/keys.txt` automatically. Add a value to the YAML,
declare it in `modules/features/system/sops.nix`, then read it in configuration
through `config.sops.secrets.<name>.path`, so the value stays out of the store:

```nix
sops.secrets.example = {
  owner = config.username;
  mode = "0400";
};
```

## Rotation

The full steps for rotating the shared key and re-encrypting the files are in
[`secrets/README.md`](../../secrets/README.md).
