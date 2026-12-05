#!/usr/bin/env bash
# Build a Pi's SD image: support/rpi-sdimage.sh <host> [/dev/sdX]
# Given a device, also flash it and add the Pi's SSH host key, which can't be
# part of the image (it would end up in the Nix store). The Pi needs the key
# on first boot to decrypt its Wi-Fi and user passwords.
set -euo pipefail

host=${1:?usage: rpi-sdimage.sh <host> [/dev/sdX]}
dev=${2:-}
cd "$(dirname "$0")/.."

nom() {
	if type -P nom >/dev/null; then
		command nom "$@"
	else
		nix run nixpkgs#nix-output-monitor -- "$@"
	fi
}

sops() {
	if type -P sops >/dev/null; then
		command sops "$@"
	else
		nix run nixpkgs#sops -- "$@"
	fi
}

# One build with progress (nix-output-monitor), system and image together.
link="result-sdimage-$host"
nom build ".#nixosConfigurations.$host.config.system.build.sdImage" --out-link "$link"
img=$(echo "$(readlink -f "$link")"/sd-image/*.img)

if [ -z "$dev" ]; then
	echo "Image: $img"
	echo "To flash it and add the host key: $0 $host /dev/sdX"
	exit 0
fi

lsblk "$dev"
read -rp "Erase $dev and write $host to it? [y/N] " ok
[ "$ok" = y ] || exit 1

# Decrypt first, so a missing Yubikey fails before anything is written.
key=$(sops --decrypt --extract '["ssh_host_ed25519_key"]' "hosts/$host/ssh-host-key.yaml")

echo '> Flashing'
sudo dd if="$img" of="$dev" bs=4M conv=fsync status=progress
sudo blockdev --rereadpt "$dev"
sudo udevadm settle

echo '> Adding the SSH host key'
root=$(lsblk -lnpo NAME,LABEL "$dev" | awk '$2 == "NIXOS_SD" {print $1}')
[ -n "$root" ] || {
	echo "no NIXOS_SD partition on $dev" >&2
	exit 1
}
mnt=$(mktemp -d)
sudo mount "$root" "$mnt"
trap 'sudo umount "$mnt" && rmdir "$mnt"' EXIT
sudo install -d -m 755 "$mnt/etc" "$mnt/etc/ssh"
printf '%s\n' "$key" | sudo sh -c "umask 077 && cat >'$mnt/etc/ssh/ssh_host_ed25519_key'"
sudo install -m 644 "hosts/$host/ssh-host-key.pub" "$mnt/etc/ssh/ssh_host_ed25519_key.pub"
echo "> Done: put the card into $host"
