#!/usr/bin/env bash
# Build a host's offline installer ISO (README.md, option 2), showing build
# progress with nix-output-monitor: installer/build-iso.sh <host>
# Heavy: run it on ron-desktop. Leaves ./result-installer-<host>.
set -euo pipefail

host=${1:?usage: build-iso.sh <host>}
cd "$(dirname "$0")/.."

nom() {
	if type -P nom >/dev/null; then
		command nom "$@"
	else
		nix run nixpkgs#nix-output-monitor -- "$@"
	fi
}

link="result-installer-$host"
nom build ".#installer-$host" --out-link "$link"
iso=$(echo "$(readlink -f "$link")"/iso/*.iso)
echo "ISO: $iso"
echo "Flash it: sudo dd if=$iso of=/dev/sdX bs=4M status=progress oflag=sync"
