#!/usr/bin/env bash
# Run by the installer devshell (installer/shell.nix) on entry, as root:
# gpg with the Yubikey, then clone this repo over SSH with the Yubikey's key
# and unlock it. Safe to run again (`installer-setup`).
set -euo pipefail

repo=${INSTALL_REPO:?}
url=git@github.com:TwoUnderscorez/nixos-config.git
admin_fpr=5DE0642F309B3B5E5968FC57941EC24905321CCF

[ "$(id -u)" = 0 ] || {
	echo "run the installer shell as root: sudo nix-shell https://yutk.in/nixos-installer" >&2
	exit 1
}

# A throwaway keyring on tmpfs. Its agent also serves the Yubikey's SSH key.
if [ ! -f "$GNUPGHOME/gpg-agent.conf" ]; then
	install -d -m 700 "$GNUPGHOME"
	{
		echo "pinentry-program $(command -v pinentry-curses)"
		echo enable-ssh-support
	} >"$GNUPGHOME/gpg-agent.conf"
fi

# As root, gpg talks to the Yubikey over USB by itself. If that fails, fall
# back to pcscd like the installed systems use.
if ! gpg --card-status >/dev/null 2>&1; then
	echo "gpg can't reach the Yubikey directly, using pcscd" >&2
	pgrep -x pcscd >/dev/null || PCSCLITE_HP_DROPDIR=$CCID_DRIVERS pcscd
	echo disable-ccid >"$GNUPGHOME/scdaemon.conf"
	gpgconf --kill scdaemon
	sleep 2
	gpg --card-status >/dev/null
fi

SSH_AUTH_SOCK=$(gpgconf --list-dirs agent-ssh-socket)
export SSH_AUTH_SOCK
gpg-connect-agent updatestartuptty /bye >/dev/null # PIN prompts on this terminal
ssh-add -L >/dev/null || {
	echo "the gpg agent doesn't offer the Yubikey's SSH key" >&2
	exit 1
}

[ -d "$repo/.git" ] || git clone "$url" "$repo"

# The public half of the Yubikey's GPG key, for decrypting and signing.
gpg --list-keys "$admin_fpr" >/dev/null 2>&1 ||
	gpg --quiet --import "$repo/users/ronyu/public.asc"

# git-crypt refuses to unlock twice; private/settings.nix is always encrypted.
if [ "$(dd if="$repo/private/settings.nix" bs=1 skip=1 count=8 status=none)" = GITCRYPT ]; then
	(cd "$repo" && git-crypt unlock)
fi
