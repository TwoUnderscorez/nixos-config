#!/usr/bin/env bash
# Reinstall a host from this repo, WIPING the disks in its disko config.
# Run as root from a NixOS live system with the Yubikey plugged in. See
# installer/README.md; normally started by `install-<host>` on the offline
# ISO or by `install-host` in the installer devshell (shell.nix) on a stock ISO.
#
# Environment:
#   INSTALL_HOST            host to install (hosts/<host>)
#   Offline ISO (nothing is downloaded):
#     INSTALL_SYSTEM        prebuilt system closure
#     INSTALL_DISKO_DESTROY prebuilt disko scripts: wipe the disks, then
#     INSTALL_DISKO_FORMAT  partition, format and mount them
#     INSTALL_INFO          JSON from installer/info.nix
#     INSTALL_HOST_KEY_FILE, INSTALL_PUBKEY
#   Stock ISO (built from the flake, downloads everything):
#     INSTALL_FLAKE         unlocked checkout of this repo
#
# Secrets: the LUKS passphrase and user passwords are typed in. The host's
# SSH key is decrypted with the Yubikey from hosts/<host>/ssh-host-key.yaml;
# sops-nix then uses it to decrypt everything else on boot.
set -euo pipefail

admin_fpr=5DE0642F309B3B5E5968FC57941EC24905321CCF

host=${INSTALL_HOST:?INSTALL_HOST is not set}
flake=${INSTALL_FLAKE:-}
system=${INSTALL_SYSTEM:-}
disko_destroy=${INSTALL_DISKO_DESTROY:-}
disko_format=${INSTALL_DISKO_FORMAT:-}
info=${INSTALL_INFO:-}
host_key_file=${INSTALL_HOST_KEY_FILE:-$flake/hosts/$host/ssh-host-key.yaml}
pubkey=${INSTALL_PUBKEY:-$flake/users/ronyu/public.asc}

step() { printf '\n\033[1;34m==> %s\033[0m\n' "$*"; }

# Run a nix command with nix-output-monitor's view of its downloads and
# copies (from nix's machine-readable log); its output stays on stdout.
with_nom() {
	local nom=(nom --json)
	type -P nom >/dev/null || nom=(nix run nixpkgs#nix-output-monitor -- --json)
	{ "$@" --log-format internal-json -v 2>&1 1>&3 3>&- | "${nom[@]}" >&2 3>&-; } 3>&1
}

# Build a flake attribute with nix-output-monitor's progress view and print
# its store path. Extra arguments go to `nix build`.
build() {
	local attr=$1 link
	shift
	link=$(mktemp -u -p /run nix-out.XXXXXX)
	if type -P nom >/dev/null; then
		nom build "$attr" --out-link "$link" "$@" >&2
	else
		nix run nixpkgs#nix-output-monitor -- build "$attr" --out-link "$link" "$@" >&2
	fi
	readlink "$link"
	rm -f "$link"
}
warn() { printf '\033[1;33mwarning:\033[0m %s\n' "$*" >&2; }
die() {
	printf '\033[1;31merror:\033[0m %s\n' "$*" >&2
	exit 1
}

[ "$(id -u)" = 0 ] || die "run as root"
[ -d /sys/firmware/efi ] || die "not booted in UEFI mode"
[ -n "$system" ] || [ -n "$flake" ] || die "set INSTALL_SYSTEM or INSTALL_FLAKE"
[ -f "$host_key_file" ] || die "no encrypted host key at $host_key_file"

# gpg with the Yubikey, in a throwaway keyring on tmpfs.
export GNUPGHOME=${GNUPGHOME:-/run/install-gnupg}
GPG_TTY=$(tty || true)
export GPG_TTY
setup_yubikey() {
	if gpg --list-secret-keys "$admin_fpr" >/dev/null 2>&1; then
		return
	fi
	install -d -m 700 "$GNUPGHOME"
	echo "pinentry-program $(command -v pinentry-curses)" >"$GNUPGHOME/gpg-agent.conf"
	# If pcscd runs it owns the reader, and gpg's own CCID driver would fight it.
	if [ -S /run/pcscd/pcscd.comm ]; then
		echo disable-ccid >"$GNUPGHOME/scdaemon.conf"
	fi
	gpg --quiet --import "$pubkey"
	gpg --card-status >/dev/null || die "can't reach the Yubikey"
	gpg --list-secret-keys "$admin_fpr" >/dev/null 2>&1 ||
		die "the Yubikey doesn't hold key $admin_fpr"
}

if [ -z "$info" ]; then
	step "Evaluating $host"
	info=$(mktemp)
	nix eval --json "$flake#nixosConfigurations.$host.config" \
		--impure --apply "import $flake/installer/info.nix" >"$info"
fi

# Before touching the disks, so a missing Yubikey aborts early.
step "Decrypting the SSH host key of $host (Yubikey PIN/touch)"
setup_yubikey
key=$(mktemp -p /run) # tmpfs, mode 600
trap 'rm -f "$key"' EXIT
sops --decrypt --extract '["ssh_host_ed25519_key"]' "$host_key_file" >"$key"
ssh-keygen -y -f "$key" >/dev/null || die "the decrypted host key is invalid"

if [ -z "$disko_destroy" ] || [ -z "$disko_format" ]; then
	step "Building the disko scripts"
	attrs="$flake#nixosConfigurations.$host.config.system.build"
	disko_destroy=$(build "$attrs.destroyScript")
	disko_format=$(build "$attrs.formatMount")
fi

# disko's destroyScript is the script itself, formatMount a package with it
# in bin/.
for var in disko_destroy disko_format; do
	if [ -d "${!var}" ]; then
		scripts=("${!var}"/bin/*)
		[ "${#scripts[@]}" = 1 ] || die "expected one script in ${!var}/bin"
		printf -v "$var" %s "${scripts[0]}"
	fi
done

# disko doesn't ask before wiping, so ask here.
mapfile -t disks < <(jq -r '.disks[]' "$info")
[ "${#disks[@]}" -gt 0 ] || die "$host has no disks in its disko config"
step "These disks will be ERASED"
for disk in "${disks[@]}"; do
	[ -e "$disk" ] || die "$disk not found; check hosts/$host/disko.nix"
	lsblk -o NAME,SIZE,MODEL,FSTYPE,LABEL "$disk"
done
read -rp "Type yes to erase them: " answer
[ "$answer" = yes ] || die "cancelled; nothing was changed"

step "Wiping"
"$disko_destroy"

# disko's wipe clears the old partition tables on disk, but the kernel can
# keep using the old ones (disko ignores a failed reload). Formatting the new
# partitions then follows the old boundaries, e.g. a corrupt /boot on the
# first install over an old layout. So reload them, and stop if that fails.
step "Reloading the partition tables"
for disk in "${disks[@]}"; do
	tries=0
	until udevadm settle && blockdev --rereadpt "$disk"; do
		tries=$((tries + 1))
		if [ "$tries" -ge 5 ]; then
			lsblk "$disk" >&2
			die "the kernel won't reload the partition table of $disk: something still uses it. Reboot the installer and run it again."
		fi
		sleep 1
	done
done

step "Partitioning, formatting and mounting (asks for the new LUKS passphrase)"
"$disko_format"

step "Restoring the host key"
install -D -m 600 "$key" /mnt/etc/ssh/ssh_host_ed25519_key
ssh-keygen -y -f "$key" >/mnt/etc/ssh/ssh_host_ed25519_key.pub

# Hibernation resumes from a fixed offset into the swapfile, which a fresh
# filesystem may place elsewhere.
want=$(jq -r '.resumeOffset // empty' "$info")
mapfile -t swapfiles < <(jq -r '.swapFiles[]' "$info")
if [ -n "$want" ]; then
	for swapfile in "${swapfiles[@]}"; do
		[ -f "/mnt$swapfile" ] || continue
		got=$(btrfs inspect-internal map-swapfile -r "/mnt$swapfile")
		if [ "$got" != "$want" ]; then
			warn "$swapfile is now at resume_offset=$got, the config says $want."
			warn "Update it in hosts/$host/hardware-configuration.nix and switch, or resuming from hibernation will fail."
		fi
	done
fi

if [ -z "$system" ]; then
	# Like `nixos-install --flake`, but with a progress view. Built straight
	# into the new system's store, not the live system's (RAM). Substitutes
	# from the live store (auto) and the host's own caches (e.g. attic on the
	# LAN) too.
	step "Building $host"
	# The .drv files go to the live store (--eval-store auto), where nom reads
	# them for its progress view; outputs still go to /mnt. nix build would
	# copy the .drv files and their sources to /mnt itself, checking
	# signatures, and paths the live ISO already has (registered without any)
	# fail that ("lacks a signature by a trusted key"). We just made them, so
	# copy them unchecked; downloaded and built outputs are still checked.
	drv=$(with_nom nix eval --raw "$flake#nixosConfigurations.$host.config.system.build.toplevel.drvPath")
	with_nom nix copy --no-check-sigs --to /mnt --derivation "$drv"
	system=$(build "$drv^*" \
		--store /mnt --eval-store auto \
		--option extra-substituters "auto?trusted=1 $(jq -r '.substituters | join(" ")' "$info")" \
		--option extra-trusted-public-keys "$(jq -r '.trustedPublicKeys | join(" ")' "$info")")
fi

step "Installing NixOS"
nixos-install --system "$system" --no-root-passwd --no-channel-copy

step "Setting user passwords"
mapfile -t users < <(jq -r '.users[]' "$info")
for user in "${users[@]}"; do
	echo "Password for $user:"
	until nixos-enter --root /mnt -c "passwd $user"; do :; done
done

if [ -n "$flake" ] && [ -d /mnt/home/ronyu ]; then
	step "Copying the repo to /home/ronyu/nix"
	owner=$(awk -F: '$1 == "ronyu" {print $3 ":" $4}' /mnt/etc/passwd)
	cp -a "$flake" /mnt/home/ronyu/nix
	chown -R "$owner" /mnt/home/ronyu/nix
fi

step "Done. Reboot into $host."
