{
  config,
  pkgs,
  unstable-pkgs,
  lib,
  inputs,
  ...
}: let
  hostname = "ron-desktop";
  # Models selectable at Strata startup (only the chosen one is served).
  strataModels = [
    "deepseek-v4.1-flash-gsq-rco-iq1_s"
    "qwen3.8-flash-next-coder-iq1_m"
    "qwen3.8-flash-next-iq3_s"
  ];
in {
  imports = [
    inputs.disko.nixosModules.disko
    ./hardware-configuration.nix
    ./disko.nix
  ];
  # Kernel image
  boot.kernelPackages = pkgs.linuxPackages_latest;
  # boot.kernelPackages = pkgs.linuxPackagesFor (pkgs.linux_testing.override {
  #   argsOverride = let
  #     version = "7.3.5";
  #   in rec {
  #     inherit version;
  #     modDirVersion = version;
  #     src = pkgs.fetchurl {
  #       url = "https://cdn.kernel.org/pub/linux/kernel/v${lib.versions.major version}.x/linux-${version}.tar.xz";
  #       sha256 = "sha256-jyk/g9VPC3ub5Whj68Xk6nnXPlMLSuVcVyvpfvOfCZA=";
  #     };
  #   };
  # });

  # Set hostname
  networking.hostName = hostname;

  basicGuiUtils.enable = true;
  basicUtils.enable = true;
  comma.enable = true;
  neovim.enable = true;
  reCliUtils.enable = false;
  gaming.enable = true;
  patched-ath12k-firmware = {
    enable = true;
    fw-name = "bus=pci,vendor=17cb,device=1107,subsystem-vendor=1eac,subsystem-device=8001,qmi-chip-id=2,qmi-board-id=255";
    fw-board2 = "WCN7850/hw2.0/board-2.bin";
    fw-file = "bus=pci,vendor=17cb,device=1107,subsystem-vendor=105b,subsystem-device=e0eb,qmi-chip-id=2,qmi-board-id=255.bin";
  };

  mediatek-bt-firmware.enable = true;

  virtualisation.waydroid.enable = true;
  virtualisation.waydroid.package = unstable-pkgs.waydroid-nftables;

  bluetooth.enable = true;
  fingerprint.enable = false;
  nvidia.enable = true;
  sshd.enable = true;
  plymouth.enable = true;
  ups.aviem.enable = true;
  personalCloud.enable = true;
  hexos-shares.enable = true;
  printers.enable = true;
  pia.enable = true;

  services.joycond.enable = true;

  user-ronyu.enable = true;

  # Hibernate: https://nixos.wiki/wiki/Hibernation
  boot.kernelParams = ["resume_offset=2209288"];
  # The LUKS mapping, whose name (unlike the filesystem's UUID) survives a
  # reinstall. resume_offset may not; installer/install.sh warns if it moved.
  boot.resumeDevice = "/dev/mapper/crypted";
  powerManagement.enable = true;

  fileSystems."/mnt/WD500GB" = {
    device = "/dev/disk/by-uuid/3852cea1-56ba-41d2-8c62-1bee5d682940";
    fsType = "ext4";
    options = [
      "users" # Allows any user to mount and unmount
      "nofail" # Prevent system from failing if this drive doesn't mount
      "rw"
      "exec"
      # "umask=000" # anyone can read, write or execute any file or directory
    ];
  };

  zramSwap = {
    enable = true;
    priority = 5;
    memoryPercent = 25;
  };

  boot.loader.systemd-boot = {
    # To determine the name of the windows boot drive, boot into edk2 first, then run
    # `map -c` to get drive aliases, and try out running `FS1:`, then `ls EFI` to check
    # which alias corresponds to which EFI partition.
    windows = {
      "11Pro" = {
        title = "Windows 11 Pro";
        efiDeviceHandle = "FS1";
        sortKey = "z0_windows";
      };
    };
    edk2-uefi-shell = {
      enable = true;
      sortKey = "z1_efishell";
    };
  };

  # Enables DHCP on each ethernet and wireless interface. In case of scripted networking
  # (the default) this is the recommended approach. When using systemd-networkd it's
  # still possible to use this option, but it's recommended to use it in conjunction
  # with explicit per-interface declarations with `networking.interfaces.<interface>.useDHCP`.
  networking.useDHCP = lib.mkDefault true;
  # networking.interfaces.enp6s0.useDHCP = lib.mkDefault true;

  services.ollama = {
    enable = true;
    package = unstable-pkgs.ollama-cuda;
    home = "/mnt/WD500GB/ollama";
    loadModels = [
      "nomic-embed-text"
      "mxbai-embed-large"
      "all-minilm:33m"
      "all-minilm:22m"
      "mistral-nemo:12b"
      "qwen3.8:27b"
      "qwen3.6:35b"
      "qwen3-embedding:8b"
      "qwen3-embedding:8b-fp16"
      "gemma4:31b"
    ];
    host = "127.0.0.1";
    openFirewall = true;
  };
  home-manager.users.ronyu = {
    pi-coding-agent.extraProviders.strata = {
      baseUrl = "http://127.0.0.1:8080/v1";
      api = "openai-completions";
      apiKey = "strata";
      models =
        map (id: {
          inherit id;
          contextWindow = 131072;
        })
        strataModels;
    };
    programs.opencode = {
      settings = {
        provider = {
          ollama = {
            npm = "@ai-sdk/openai-compatible";
            name = "Ollama (local)";
            options = {
              baseURL = "http://localhost:11434/v1";
            };
            models = {
              "gemma4:26b-128k".name = "gemma4:26b-128k";
              "qwen3.5:27b-128k".name = "qwen3.5:27b-128k";
              "qwen3.6:64k".name = "qwen3.6:64k";
              "hf.co/unsloth/Qwen3.6-35B-A3B-GGUF:UD-Q8_K_XL".name = "hf.co/unsloth/Qwen3.6-35B-A3B-GGUF:UD-Q8_K_XL";
              "qwen3.8:27b-64k".name = "qwen3.8:27b-64k";
            };
          };
          strata = {
            npm = "@ai-sdk/openai-compatible";
            name = "Strata (local)";
            options = {
              baseURL = "http://127.0.0.1:8080/v1";
            };
            models = lib.genAttrs strataModels (id: {name = id;});
          };
        };
      };
    };
  };

  # To build aarch64 config
  boot.binfmt.emulatedSystems = ["aarch64-linux"];

  environment.systemPackages = with pkgs;
    [
      python312Packages.ipython
      nut
    ]
    ++ (with unstable-pkgs; [
      gamescope
      android-tools
      solidcraft
    ]);

  systemd.services.fix-sleep = {
    description = "Disable ACPI wakeup devices that wake the PC right after sleep/hibernate";
    # https://discourse.nixos.org/t/how-to-modify-systemd-script/38235/3 https://github.com/NixOS/nixpkgs/issues/81136 https://askubuntu.com/questions/1395148/pc-wakes-up-immediately-after-suspend#1469469
    serviceConfig = {
      Type = "oneshot";
      RemainAfterExit = true;
      ExecStart = lib.getExe (pkgs.writeShellApplication {
        name = "fix-sleep";
        runtimeInputs = [pkgs.gnugrep];
        text = builtins.readFile ./fix-sleep.sh;
      });
    };
    wantedBy = ["multi-user.target"];
  };
}
