# Reinstalling a host

Everything needed is a Yubikey and either the offline installer USB
(option 2) or any NixOS live ISO plus internet (option 1). Both run
`install.sh`, which **wipes the disks in the host's disko config** after
showing them and asking you to type `yes`.

Secrets during the install:

- **typed in**: the Yubikey PIN, the LUKS passphrase and the user passwords;
- **decrypted with the Yubikey**: the host's SSH key, from
  `hosts/<host>/ssh-host-key.yaml`. Restoring the old key keeps the host's
  identity, so sops-nix can decrypt the other secrets on first boot and
  `known_hosts` entries elsewhere stay valid.

## Option 2: offline installer ISO

Build it on a machine running this config, then flash it:

```sh
installer/build-iso.sh ron-desktop   # heavy: build on ron-desktop; shows progress
sudo dd if=result-installer-ron-desktop/iso/nixos-installer-ron-desktop*.iso of=/dev/sdX bs=4M status=progress oflag=sync
```

It contains the prebuilt system, so it's large and must be rebuilt to
install a newer config. To install: boot it (UEFI), plug in the Yubikey and
run `sudo install-ron-desktop`.

## Option 1: stock NixOS ISO + internet

Boot any recent NixOS ISO (UEFI), connect to the internet, plug in the
Yubikey, then:

```sh
sudo nix-shell https://yutk.in/nixos-installer
```

That domain redirects to this repo's GitHub tarball, whose root
`default.nix` is loaded with classic Nix: live ISOs have flakes off, and
classic Nix doesn't read `flake.lock` (encrypted in a plain fetch). It
(`installer/entry.nix`) sets up the Yubikey, clones this repo over SSH into
`/tmp/nixos-config`, unlocks it, then enters the main flake's installer
shell (`installer/shell.nix`), which can use the whole config. If that shell
fails to build, you stay in a basic one with the Yubikey, git and the
checkout, to fix it. To come back later, run the same command; it skips what's
already done.

The installer shell is set up to sign commits with the Yubikey and push, and
its tools come from the same nixpkgs as the hosts. It prints the commands for:

- regenerating the host's `hardware-configuration.nix`, editing its
  `disko.nix`, then commit and push;
- `wg-yutkin up <host>`: the home VPN, so the install can use attic;
- `install-host <host>`: builds the host from the checkout and installs it;
  the unlocked repo is copied to `/home/ronyu/nix`.

`default.nix` pins nixpkgs to the main flake's commit, so the installer
shell reuses that download; keep them together when updating (it works
either way).

## After installing

- If the installer warned about `resume_offset`, update it in
  `hosts/<host>/hardware-configuration.nix` and switch; until then,
  resuming from hibernation fails.
- Clone the repo (option 2) and `git-crypt unlock` it.

## Raspberry Pis

The Pis aren't installed with `install.sh`; they boot from an SD image.
The image can't contain the host key (it would be in the Nix store), so:

```sh
support/rpi-sdimage.sh home-pi /dev/sdX   # build, flash, then add the host key
support/rpi-deploy.sh home-pi             # later updates over SSH
```

## Host keys

Every host's sops identity is its SSH host key,
`/etc/ssh/ssh_host_ed25519_key`, whether or not it runs sshd. Each key is
backed up in `hosts/<host>/ssh-host-key.yaml` (only the Yubikey can decrypt
it), next to its public key `ssh-host-key.pub`. A host never gets its key
from Nix; it is put in place by `install.sh`, `rpi-sdimage.sh` or:

```sh
installer/restore-host-key.sh <host>   # locally if run on <host>, else over SSH
```

It does nothing if the key is already there, and must run before the
first switch to a config whose secrets are encrypted to that key.

### Adding a host

Back up an existing key (or create one with `ssh-keygen -t ed25519 -N ""`),
then add the host's age key to `.sops.yaml` and `sops updatekeys` the
files it should read:

```sh
host=ron-desktop
{ echo 'ssh_host_ed25519_key: |'; ssh "$host" sudo cat /etc/ssh/ssh_host_ed25519_key | sed 's/^/  /'; } |
  sops encrypt --input-type yaml --output-type yaml \
    --filename-override "hosts/$host/ssh-host-key.yaml" /dev/stdin >"hosts/$host/ssh-host-key.yaml"
ssh "$host" cat /etc/ssh/ssh_host_ed25519_key.pub >"hosts/$host/ssh-host-key.pub"
ssh-to-age -i "hosts/$host/ssh-host-key.pub"   # recipient for .sops.yaml
```

`.#installer-<host>` exists for every host with a key backup and a disko
config. For a work host, list both files in the host's `.gitattributes` so
git-crypt hides them too.
