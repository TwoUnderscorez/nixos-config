{
  inputs,
  config,
  pkgs,
  unstable-pkgs,
  lib,
  osConfig,
  ...
}: let
  inherit (osConfig.user-ronyu) isWork;
  userName = osConfig.users.users.ronyu.description;
  userEmail =
    if isWork
    then "ron.yutkin@cellebrite.com"
    else "ron@yutk.in";
in {
  imports = [
    ../../modules/home
    ./plasma/plasma-config.nix
    ./mango.nix
    ./kitty.nix
    ./yazi.nix
    ./waymon.nix
    ./vscode.nix
  ];

  # home.username and home.homeDirectory are set by Home Manager's NixOS
  # module from users.users.ronyu.
  home.stateVersion = "25.05";

  programs.home-manager.enable = true;

  tmux.enable = true;
  zed.enable = true;
  pi-coding-agent.enable = true;
  firefox = {
    enable = true;
    inherit isWork;
  };

  home.file = {
    hyprland = {
      enable = true;
      source = ./hypr;
      target = ".config/hypr";
      recursive = true;
    };
    # IDA Pro Theme
    ida-pro-theme = {
      enable = true;
      source = ./ida-pro/themes/my-dark;
      target = ".idapro/themes/my-dark";
    };
    # KDE Theme outside of Plasma
    ## Rebuild cache: kbuildsycoca6 --noincremental
    kde-globals = {
      enable = true;
      force = true;
      source = ./plasma/kdeglobals;
      target = ".config/kdeglobals";
    };
  };

  home.packages = with pkgs; [
    slurp
    grim
    swappy
  ];

  programs.zellij = {
    enable = true;
    package = unstable-pkgs.zellij;
  };

  programs.gpg = {
    enable = true;
    publicKeys = [
      {
        source = ./public.asc;
        trust = 5;
      }
    ];
    # for yubioath-flutter
    scdaemonSettings = {
      disable-ccid = true;
    };
  };

  programs.git = {
    enable = true;
    lfs.enable = true;
    settings = {
      user = {
        name = userName;
        email = userEmail;
      };
    };
    signing = {
      key = "5DE0642F309B3B5E5968FC57941EC24905321CCF";
      signByDefault = true;
    };
  };

  programs.konsole = {
    enable = true;
    defaultProfile = "ronyu";
    customColorSchemes = {
      ronyu = ./plasma/konxole.colorscheme;
    };
    profiles = {
      ronyu = {
        font.size = 14;
        font.name = "Atkinson Hyperlegible Mono";
        command = "${config.programs.tmux.package}/bin/tmux";
        colorScheme = "ronyu";
      };
    };
  };

  programs.ssh = import ./ssh_config.nix {
    inherit isWork pkgs;
  };

  programs.bash.enable = true;
  programs.ripgrep.enable = true;
  programs.starship = {
    enable = true;
    enableBashIntegration = true;
  };
  programs.direnv = {
    enable = true;
    nix-direnv.enable = true;
    enableBashIntegration = true;
  };
  programs.zoxide = {
    enable = true;
    options = [
      "--cmd cd"
    ];
    enableBashIntegration = true;
  };

  programs.opencode = {
    enable = true;
    enableMcpIntegration = true;
    package = unstable-pkgs.opencode;
    skills = {
      rust-skills = pkgs.fetchgit {
        url = "https://github.com/leonardomso/rust-skills.git";
        hash = "sha256-B6E8JP78/wDdJYHp1l5cpEgxRuCzAhOhUtst4pueMw0=";
        rev = "fd2a861ab0406a4ac536a55274d14ea6fd1ca9c9";
      };
    };
  };

  xdg.enable = true;
  xdg.mimeApps.enable = true;
  xdg.mimeApps.defaultApplications = {
    "inode/directory" = ["org.kde.dolphin.desktop"];
  };
}
