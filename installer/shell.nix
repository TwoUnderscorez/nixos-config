# The installer shell: install a host from a stock NixOS live ISO with only
# the Yubikey and an internet connection (option 1 in README.md). It's the
# main flake's devShells.installer, so it can use the whole config; you get
# here through the small installer flake (entry.nix), as root:
#
#   sudo nix --extra-experimental-features 'nix-command flakes' \
#     develop 'github:TwoUnderscorez/nixos-config?dir=installer'
#
# or, once that has cloned and unlocked the repo, directly:
#
#   sudo nix develop /tmp/nixos-config#installer
#
# It provides `install-host`, `wg-yutkin` and `installer-setup`, and the
# tools from this flake's nixpkgs (e.g. nixos-generate-config of the release
# the hosts run).
{pkgs}: let
  common = import ./common.nix {inherit pkgs;};

  wg-yutkin = pkgs.writeShellApplication {
    name = "wg-yutkin";
    runtimeInputs = with pkgs; [jq sops wireguard-tools];
    text = builtins.readFile ./wg-yutkin.sh;
  };

  # The checkout's own install.sh, so edits to it apply.
  install-host = pkgs.writeShellApplication {
    name = "install-host";
    text = ''
      INSTALL_HOST=''${1:?usage: install-host <host>} INSTALL_FLAKE=$INSTALL_REPO \
        exec bash "$INSTALL_REPO/installer/install.sh"
    '';
  };
in
  pkgs.mkShell (common.env
    // {
      packages = with pkgs; [
        common.setup
        wg-yutkin
        install-host
        # install.sh, and editing the checkout
        git
        git-crypt
        gnupg
        pinentry-curses
        sops
        jq
        openssh
        btrfs-progs
        nix-output-monitor
        nixos-install-tools
        alejandra
        nano
      ];

      shellHook = ''
        export PS1='(installer) \w # '
        ${common.agentHook}
        if [ -d "$INSTALL_REPO/.git" ]; then
          # Commit signing through the environment rather than .git/config,
          # which install.sh copies to the installed system. Commit as whoever
          # made the last commit.
          export GIT_CONFIG_COUNT=4 \
            GIT_CONFIG_KEY_0=user.name GIT_CONFIG_VALUE_0="$(git -C "$INSTALL_REPO" log -1 --format=%an)" \
            GIT_CONFIG_KEY_1=user.email GIT_CONFIG_VALUE_1="$(git -C "$INSTALL_REPO" log -1 --format=%ae)" \
            GIT_CONFIG_KEY_2=user.signingkey GIT_CONFIG_VALUE_2=5DE0642F309B3B5E5968FC57941EC24905321CCF \
            GIT_CONFIG_KEY_3=commit.gpgsign GIT_CONFIG_VALUE_3=true
          cd "$INSTALL_REPO"
          cat <<'EOF'

        The repo is unlocked in /tmp/nixos-config (you're in it), set up to
        commit (signed with the Yubikey) and push to GitHub. For a host HOST:

          nixos-generate-config --no-filesystems --show-hardware-config >hosts/HOST/hardware-configuration.nix
          alejandra hosts/HOST/hardware-configuration.nix
          ls -l /dev/disk/by-id/ | grep -v part     # the disk for disko.nix
          nano hosts/HOST/disko.nix
          git add -A && git commit -m "HOST: ..." && git push

          wg-yutkin up HOST      # home VPN, for the attic cache (down: wg-yutkin down)
          install-host HOST      # wipes the disk after you type yes

        EOF
        else
          echo "No checkout in $INSTALL_REPO yet: run installer-setup, then enter this shell again."
        fi
      '';
    })
