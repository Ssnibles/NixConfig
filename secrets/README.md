# Secrets

Secrets are encrypted with [sops](https://github.com/getsops/sops) and
decrypted at activation by [sops-nix](https://github.com/Mic92/sops-nix).

- `.sops.yaml` at the repository root lists the recipients and the path rules.
- `secrets/common.yaml` holds the encrypted values and is committed.
- `/run/secrets/<name>` holds the decrypted values on a running host.

## Shared key

One age key is shared by every machine and kept in the password manager. The
private half is installed on each host at `/var/lib/sops-nix/key.txt`, outside
the Nix store. The public half is the `shared` recipient in `.sops.yaml`.

The key was created on the desktop with:

```bash
mkdir -p ~/.config/sops/age
age-keygen -o ~/.config/sops/age/keys.txt
```

Import `~/.config/sops/age/keys.txt` into the password manager. The same file
lets `sops` edit secrets without sudo. Keep a copy on every machine you edit
from.

A host SSH key can be added as an extra recipient. sops tries every identity
it is given, but `/var/lib/sops-nix/key.txt` must still exist while
`sops.age.keyFile` is set.

## Set up a host

Copy the key from the password manager to the host, then run:

```bash
sudo secrets/install-key.sh path/to/keys.txt
```

Or paste it:

```bash
sudo secrets/install-key.sh
```

The script stores it root-only at `/var/lib/sops-nix/key.txt` and prints the
public key so it can be checked against `.sops.yaml`. A fresh install needs this
before the first switch. `install.sh --sops-key <path>` does it during install.

## Edit secrets

```bash
sops secrets/common.yaml
```

sops reads `~/.config/sops/age/keys.txt` automatically. Add a value to the YAML,
then declare it in `modules/features/system/sops.nix`:

```nix
sops.secrets.example = {
  owner = config.username;
  mode = "0400";
};
```

The decrypted file appears at `/run/secrets/example` after a switch. Read it
through `config.sops.secrets.example.path`, not the value, so it never enters
the Nix store.

## Add a host SSH key as a recipient

Host public keys are not sensitive. Convert one with:

```bash
nix run nixpkgs#ssh-to-age -- -i /etc/ssh/ssh_host_ed25519_key.pub
```

Add the result to `.sops.yaml` under `keys` and to the `age` list in the
matching `creation_rules` entry, then re-encrypt:

```bash
sops updatekeys secrets/common.yaml
```

Commit the updated `secrets/common.yaml`.

## Rotate the shared key

1. Generate a new key with `age-keygen -o ~/.config/sops/age/keys.txt`.
2. Replace the `shared` recipient in `.sops.yaml`.
3. Run `sops updatekeys secrets/common.yaml`.
4. Install the new private key on every host.
5. Remove the old recipient and run `sops updatekeys` again.

## What is committed

Encrypted `secrets/*.yaml` files are safe to commit. Private keys, `*.age` files,
and the root key file are never committed. `.gitignore` keeps `secrets/` to the
encrypted YAML, this README, and the install script.
