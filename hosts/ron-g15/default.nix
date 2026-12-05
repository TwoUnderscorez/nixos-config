{
  config,
  pkgs,
  unstable-pkgs,
  inputs,
  lib,
  ...
}: let
  hostname = "ron-g15";
in {
  imports = [
    ./hardware-configuration.nix
  ];

  # Kernel image
  boot.kernelPackages = pkgs.linuxPackages_6_18;

  basicGuiUtils.enable = true;
  basicUtils.enable = true;
  comma.enable = true;
  neovim.enable = true;
  reCliUtils.enable = false;
  personalCloud.enable = true;
  gaming.enable = true;

  sshd.enable = true;
  bluetooth.enable = true;
  fingerprint.enable = false;
  plymouth.enable = true;
  hexos-shares.enable = true;

  virtualisation.waydroid = {
    enable = true;
    package = pkgs.waydroid-nftables;
  };

  nvidia.enable = true;
  hardware.nvidia.prime = {
    offload = {
      enable = true;
      enableOffloadCmd = true;
    };
    sync.enable = false;
    reverseSync.enable = false;

    intelBusId = "PCI:0@0:2:0";
    nvidiaBusId = "PCI:1@0:0:0";
  };
  boot.kernelParams = [
    "module_blacklist=amdgpu"
  ];
  services.xserver.videoDrivers = ["modesetting"];

  environment.variables = {
    __NV_PRIME_RENDER_OFFLOAD = "1";
    __NV_PRIME_RENDER_OFFLOAD_PROVIDER = "NVIDIA-G0";
    __GLX_VENDOR_LIBRARY_NAME = "nvidia";
    __VK_LAYER_NV_optimus = "NVIDIA_only";
  };

  user-ronyu = {
    enable = true;
    isWork = false;
  };

  # Thunderbolt
  services.hardware.bolt.enable = true;

  # Set hostname
  networking.hostName = hostname;

  # Only store two configs due to small efi partition
  # boot.loader.systemd-boot.configurationLimit = lib.mkForce 2;

  environment.systemPackages = with pkgs;
    [
      python312Packages.ipython
    ]
    ++ (with unstable-pkgs; [
      ]);
}
