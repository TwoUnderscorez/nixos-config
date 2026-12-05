# Offline installer ISO for one host (option 2 in README.md). It carries the
# host's prebuilt system and runs install.sh with it, so installing needs
# no network, only the Yubikey.
{
  lib,
  pkgs,
  modulesPath,
  target,
  ...
}: let
  cfg = target.config;
  host = cfg.networking.hostName;

  install = pkgs.writeShellApplication {
    name = "install-${host}";
    runtimeInputs = with pkgs; [gnupg pinentry-curses sops jq openssh btrfs-progs util-linux systemd];
    text = ''
      export INSTALL_HOST=${host}
      export INSTALL_SYSTEM=${cfg.system.build.toplevel}
      export INSTALL_DISKO_DESTROY=${cfg.system.build.destroyScript or (throw "${host} has no disko config, which the installer needs")}
      export INSTALL_DISKO_FORMAT=${cfg.system.build.formatMount}
      export INSTALL_INFO=${pkgs.writeText "install-info.json" (builtins.toJSON (import ./info.nix cfg))}
      export INSTALL_HOST_KEY_FILE=${../hosts + "/${host}/ssh-host-key.yaml"}
      export INSTALL_PUBKEY=${../users/ronyu/public.asc}
      exec ${lib.getExe pkgs.bash} ${./install.sh}
    '';
  };
in {
  imports = ["${modulesPath}/installer/cd-dvd/installation-cd-minimal.nix"];

  nixpkgs.hostPlatform = cfg.nixpkgs.hostPlatform;
  image.baseName = lib.mkForce "nixos-installer-${host}";

  # The whole target system, so installing needs no network.
  isoImage.storeContents = [cfg.system.build.toplevel];
  # Much faster than the default level 19; the image is big either way.
  isoImage.squashfsCompression = "zstd -Xcompression-level 6";

  # Newest kernel for new hardware; ZFS support usually lags behind it.
  boot.kernelPackages = pkgs.linuxPackages_latest;
  boot.supportedFilesystems.zfs = lib.mkForce false;

  boot.kernelParams = ["fbcon=font:TER16x32"];
  console = {
    inherit (cfg.console) font packages keyMap;
    earlySetup = true;
  };

  services.pcscd.enable = true; # Yubikey
  environment.systemPackages = [install pkgs.git pkgs.git-crypt];
  nix.settings.experimental-features = ["nix-command" "flakes"];

  services.getty.helpLine = ''

    To install ${host}, plug in the Yubikey and run: sudo install-${host}
  '';
}
