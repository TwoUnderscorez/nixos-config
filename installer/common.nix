# Shared by the installer shells (entry.nix, shell.nix): the setup command
# and the environment both need.
{pkgs}: let
  githubKnownHosts = pkgs.writeText "github-known-hosts" ''
    github.com ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIOMqqnkVzrm0SdG6UOoqKLsabgH5C9okWi0dh2l9GKJl
  '';
in {
  # Yubikey, clone over SSH, unlock (setup.sh).
  setup = pkgs.writeShellApplication {
    name = "installer-setup";
    runtimeInputs = with pkgs; [git git-crypt gnupg pinentry-curses pcsclite openssh procps];
    text = builtins.readFile ./setup.sh;
  };

  env = {
    INSTALL_REPO = "/tmp/nixos-config";
    GNUPGHOME = "/run/install-gnupg";
    CCID_DRIVERS = "${pkgs.ccid}/pcsc/drivers";
    GIT_SSH_COMMAND = "ssh -o UserKnownHostsFile=${githubKnownHosts} -o StrictHostKeyChecking=yes";
    NIX_CONFIG = "experimental-features = nix-command flakes";
  };

  # For both shellHooks: PIN prompts on this terminal, git over SSH with the
  # Yubikey's key.
  agentHook = ''
    GPG_TTY=$(tty)
    export GPG_TTY
    SSH_AUTH_SOCK=$(gpgconf --list-dirs agent-ssh-socket)
    export SSH_AUTH_SOCK
  '';
}
