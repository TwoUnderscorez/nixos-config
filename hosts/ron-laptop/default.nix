{
  config,
  pkgs,
  unstable-pkgs,
  inputs,
  ...
}: let
  hostname = "ron-laptop";
in {
  imports = [
    inputs.disko.nixosModules.disko
    inputs.nixos-hardware.nixosModules.lenovo-thinkpad-e14-intel
    ./hardware-configuration.nix
    ./disko.nix
  ];

  # Kernel image
  boot.kernelPackages = pkgs.linuxPackages_6_18;

  basicGuiUtils.enable = true;
  basicUtils.enable = true;
  comma.enable = true;
  neovim.enable = true;
  reCliUtils.enable = false;
  personalCloud.enable = true;

  bluetooth.enable = true;
  fingerprint.enable = false;
  plymouth.enable = true;
  printers.enable = true;
  wg-yutkin.enable = true;
  pia.enable = true;

  gaming.enable = true;

  user-ronyu = {
    enable = true;
    isWork = false;
  };

  # Thunderbolt
  services.hardware.bolt.enable = true;

  # Otherwise CI fails for some reason
  documentation.man.cache.enable = false;

  # Set hostname
  networking.hostName = hostname;

  environment.systemPackages = with pkgs;
    [
      python312Packages.ipython
    ]
    ++ (with unstable-pkgs; [
      ]);
}
