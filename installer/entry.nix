# The way into the installer, loaded by the repo's root default.nix with
# classic Nix (`sudo nix-shell https://yutk.in/nixos-installer`): it only
# needs what a plain, still-encrypted fetch of this repo has. It sets up the
# Yubikey, clones and unlocks the repo (setup.sh), then enters the main
# flake's installer shell (shell.nix), which can use the whole config. If
# that fails, this shell stays as a fallback.
{pkgs}: let
  common = import ./common.nix {inherit pkgs;};
in
  pkgs.mkShell (common.env
    // {
      packages = with pkgs; [common.setup git git-crypt gnupg pinentry-curses openssh nano];

      shellHook = ''
        export PS1='(installer-basic) \w # '
        ${common.agentHook}
        if installer-setup; then
          shell="$INSTALL_REPO#devShells.x86_64-linux.installer"
          echo "Building the installer shell from $INSTALL_REPO"
          if nix build --no-link "$shell"; then
            nix develop "$shell"
            exit
          fi
          echo
          echo "The main flake's installer shell failed to build (see above). This basic"
          echo "shell has the Yubikey, git and the unlocked checkout in $INSTALL_REPO;"
          echo "fix the flake there, then: nix develop $INSTALL_REPO#installer"
        else
          echo
          echo "Setup failed (see above). Fix it, then run installer-setup again."
        fi
      '';
    })
