{
  config,
  pkgs,
  x86_64-pkgs,
  lib,
  nixos-raspberrypi,
  ...
}: let
  hostname = "home-pi";
in {
  imports = [
    ./hardware-configuration.nix
  ];
  networking.hostName = hostname;

  nix-ld.enable = false;
  plasma.enable = false;
  containerization.enable = false;
  sshd.enable = true;

  audio.enable = false;
  networking.enable = false;
  manual.enable = false;

  user-homeuser.enable = true;
  users = {
    mutableUsers = false;
    extraUsers = {
      root.hashedPassword = "*";
      nixos.hashedPassword = "*";
    };
  };

  services.cage = {
    enable = true;
    program = "${pkgs.firefox}/bin/firefox";
    user = "homeuser";
  };

  systemd.services."cage-tty1" = {
    restartIfChanged = lib.mkForce true;
    # wait for network and DNS
    # after = [
    #   "network-online.target"
    #   "systemd-resolved.service"
    # ];
  };

  services.flatpak.enable = false;
  boot.loader.systemd-boot.enable = false;
  services.getty.autologinUser = lib.mkForce null;
  programs.hyprland.enable = false;
  programs.mango.enable = false;
  console.font = lib.mkForce "${pkgs.terminus_font}/share/consolefonts/ter-v24n.psf.gz";

  xdg.portal = {
    enable = false;
    xdgOpenUsePortal = false;
    wlr.enable = false;
    # config.common.default = "*";
    # extraPortals = [pkgs.xdg-desktop-portal-gtk];
  };
  programs.dconf.enable = false;

  programs.gnupg.agent.enable = false;

  # systemPackages
  environment.systemPackages = with pkgs; [
    vim
    htop
    file
  ];

  # Networking
  networking = {
    interfaces.wlan0 = {
      useDHCP = true;
    };

    # Don't need network manager, configure wifi networks directly to wpa supplicant
    networkmanager.enable = lib.mkForce false;

    wireless.interfaces = ["wlan0"];
  };
  home-wifi.enable = true;
}
