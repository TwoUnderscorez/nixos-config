{
  config,
  pkgs,
  unstable-pkgs,
  inputs,
  ...
}: let
  hostname = "ron-surface";
in {
  imports = [
    ./hardware-configuration.nix
    inputs.nixos-hardware.nixosModules.microsoft-surface-pro-intel
  ];

  hardware.microsoft-surface.kernelVersion = "stable";

  basicGuiUtils.enable = true;
  basicUtils.enable = true;
  comma.enable = true;
  neovim.enable = true;
  reCliUtils.enable = false;
  personalCloud.enable = true;

  bluetooth.enable = true;
  fingerprint.enable = false;
  plymouth.enable = true;
  hexos-shares.enable = true;
  wg-yutkin.enable = true;
  pia.enable = true;

  user-ronyu = {
    enable = true;
    isWork = false;
  };

  # Thunderbolt
  services.hardware.bolt.enable = true;

  # Set hostname
  networking.hostName = hostname;

  # Otherwise CI fails for some reason
  documentation.man.cache.enable = false;

  environment.systemPackages = with pkgs;
    [
      python312Packages.ipython
    ]
    ++ (with unstable-pkgs; [
      ]);
}
