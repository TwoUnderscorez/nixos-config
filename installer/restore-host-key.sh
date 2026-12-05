#!/usr/bin/env bash
# Put a host's backed-up SSH host key (hosts/<host>/ssh-host-key.yaml) in
# place as /etc/ssh/ssh_host_ed25519_key: on this machine if it is <host>,
# otherwise over SSH. Needs the Yubikey; does nothing if the key is already
# there. The key is the host's sops identity, so this must happen before
# switching it to a config whose secrets are encrypted to that key.
set -euo pipefail

host=${1:?usage: restore-host-key.sh <host>}
repo=$(cd "$(dirname "$0")/.." && pwd)
pub=$(cut -d' ' -f1,2 "$repo/hosts/$host/ssh-host-key.pub")
key=/etc/ssh/ssh_host_ed25519_key

# Run a shell command as root on the host.
if [ "$(hostname)" = "$host" ]; then
	as_root() { sudo sh -c "$1"; }
else
	# shellcheck disable=SC2029 # quoted locally on purpose
	as_root() { ssh "$host" "sudo sh -c $(printf %q "$1")"; }
fi

sops() {
	if type -P sops >/dev/null; then
		command sops "$@"
	else
		nix run nixpkgs#sops -- "$@"
	fi
}

if [ "$(as_root "cut -d' ' -f1,2 $key.pub 2>/dev/null || true")" = "$pub" ]; then
	echo "$host already has its host key"
	exit 0
fi

echo "Restoring the host key of $host (Yubikey PIN/touch)"
secret=$(sops --decrypt --extract '["ssh_host_ed25519_key"]' "$repo/hosts/$host/ssh-host-key.yaml")
printf '%s\n' "$secret" |
	as_root "install -d -m 755 /etc/ssh && umask 077 && cat >$key.new && mv $key.new $key"
as_root "cat >$key.pub" <"$repo/hosts/$host/ssh-host-key.pub"
echo "Done"
