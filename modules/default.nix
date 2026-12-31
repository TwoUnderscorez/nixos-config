{
  pkgs,
  lib,
  config,
  ...
}: {
  imports = [
    ../private/settings.nix

    ./programs/basicGuiUtils.nix
    ./programs/basicUtils.nix
    ./programs/comma.nix
    ./programs/neovim.nix
    ./programs/reCliUtils.nix
    ./programs/vbox.nix
    ./programs/personalApps.nix
    ./programs/gaming
    ./programs/ath12kfw.nix
    ./programs/mediatekbtfw.nix
    ./programs/nix-ld.nix
    ./programs/plasma.nix
    ./programs/containerization.nix

    ./services/sops.nix
    ./services/attic.nix
    ./services/networking.nix
    ./services/audio.nix
    ./services/bluetooth.nix
    ./services/fingerprint.nix
    ./services/nvidia.nix
    ./services/sshd.nix
    ./services/plymouth.nix
    ./services/ups
    ./services/hexos-shares
    ./services/printers.nix
    ./services/wg-yutkin
    ./services/home-wifi
    ./services/manual.nix
    ./services/pia
    ./services/yubikey-lock-kwallet.nix
  ];
}
