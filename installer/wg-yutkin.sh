#!/usr/bin/env bash
# The home VPN (modules/services/wg-yutkin) on a live system, e.g. so the
# install can use the attic cache: wg-yutkin up|down <host>
# The tunnel settings come from <host>'s config (any host with wg-yutkin
# enabled; they all share one identity), the keys from its sops file,
# decrypted with the Yubikey. Run as root, in the installer devshell.
set -euo pipefail

repo=${INSTALL_REPO:?}
conf=/run/wg-yutkin.conf # wg-quick names the interface after the file

case ${1:-} in
up)
	host=${2:?usage: wg-yutkin up <host>}
	echo "Reading the wg-yutkin settings of $host"
	cfg=$(nix eval --json "$repo#nixosConfigurations.$host.config" --apply '
		c: let wg = c.wg-yutkin; in
		if !wg.enable then null else {
			inherit (wg) address dns allowedIPs endpoint;
			peer = (builtins.head c.networking.wg-quick.interfaces.wg-yutkin.peers).publicKey;
			sopsFile = c.sops.secrets."wg-yutkin/private-key".sopsFile;
		}')
	[ "$cfg" != null ] || {
		echo "$host doesn't enable wg-yutkin; pass a host that does" >&2
		exit 1
	}
	get() { jq -r "$1" <<<"$cfg"; }
	sops_file=$(get .sopsFile)

	echo "Decrypting the keys (Yubikey PIN/touch)"
	key=$(sops --decrypt --extract '["private-key"]' "$sops_file")
	psk=$(sops --decrypt --extract '["pre-shared-key"]' "$sops_file")

	# wg-quick sets DNS through resolvconf; with systemd-resolved, set it below.
	dns_line=
	type -P resolvconf >/dev/null && dns_line="DNS = $(get '.dns | join(", ")')"
	umask 077
	cat >"$conf" <<EOF
[Interface]
Address = $(get '.address | join(", ")')
PrivateKey = $key
$dns_line

[Peer]
PublicKey = $(get .peer)
PresharedKey = $psk
AllowedIPs = $(get '.allowedIPs | join(", ")')
Endpoint = $(get .endpoint)
EOF
	wg-quick up "$conf"
	if [ -z "$dns_line" ] && systemctl is-active -q systemd-resolved; then
		mapfile -t servers < <(get '.dns[]')
		resolvectl dns wg-yutkin "${servers[@]}"
		resolvectl domain wg-yutkin '~.'
	fi
	echo "wg-yutkin is up; the install now also uses the attic cache."
	;;
down)
	wg-quick down "$conf"
	rm -f "$conf"
	;;
*)
	echo "usage: wg-yutkin up <host> | wg-yutkin down" >&2
	exit 1
	;;
esac
