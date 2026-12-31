{
  inputs,
  config,
  pkgs,
  unstable-pkgs,
  lib,
  ...
}: {
  imports = [
    inputs.nix-index-database.nixosModules.nix-index
    inputs.home-manager.nixosModules.home-manager
    inputs.mango.nixosModules.mango
    # inputs.stylix.nixosModules.stylix
    ./modules
    ./users
  ];
  nixpkgs.overlays = import ./modules/overlays.nix;

  nix-ld.enable = lib.mkDefault true;
  plasma.enable = lib.mkDefault true;
  containerization.enable = lib.mkDefault true;

  audio.enable = lib.mkDefault true;
  networking.enable = lib.mkDefault true;
  manual.enable = lib.mkDefault true;

  home-manager = {
    useGlobalPkgs = true;
    useUserPackages = true;
    # Shared by every Home Manager user on the host. Don't put per-user values
    # here: this is a single attrset merged with `//`, so the last user wins.
    # Per-user data is available in HM modules via `osConfig`.
    extraSpecialArgs = {
      inherit inputs unstable-pkgs;
      hostname = config.networking.hostName;
    };
    backupFileExtension = "hmbak";
    sharedModules = [
      inputs.plasma-manager.homeModules.plasma-manager
      inputs.mango.hmModules.mango
    ];
  };

  # stylix = {
  #   enable = true;
  #   # Theme list https://tinted-theming.github.io/tinted-gallery/
  #   base16Scheme = "${pkgs.base16-schemes}/share/themes/catppuccin-mocha.yaml";
  # };

  xdg.portal = {
    enable = lib.mkDefault true;
    xdgOpenUsePortal = false;
    wlr.enable = lib.mkDefault true;
    # Mango's module sends Flatpak apps' password storage to GNOME Keyring,
    # which isn't installed; our secrets are in KWallet.
    config.mango."org.freedesktop.impl.portal.Secret" = lib.mkForce ["kwallet"];
    # config.common.default = "*";
    # extraPortals = [pkgs.xdg-desktop-portal-gtk];
  };

  # Tell the kernel how much data to cache in RAM
  boot.kernel.sysctl = {
    "vm.dirty_bytes" = 128 * 1024 * 1024; # 128 MiB: writers wait beyond this
    "vm.dirty_background_bytes" = 32 * 1024 * 1024; # 32 MiB: flushing starts here
  };

  # Bootloader.
  boot.loader.systemd-boot.enable = lib.mkDefault true;
  boot.loader.systemd-boot.configurationLimit = lib.mkDefault 5;
  boot.loader.efi.canTouchEfiVariables = lib.mkDefault true;

  # Configure keymap in X11
  services.xserver.xkb = {
    layout = "us";
    variant = "";
  };

  programs.mango = {
    enable = lib.mkDefault true;
    package = pkgs.mangowc;
  };

  # DankMaterialShell, the shell of the Mango and Hyprland sessions (started
  # there by `dms run`; a systemd service would start it in Plasma too).
  programs.dux-shell = {
    enable = config.programs.mango.enable || config.programs.hyprland.enable;
    # DMS was renamed Dux.
    # On Hyprland, DMS's display settings snap the scale to one that gives a
    # whole-pixel logical size (e.g. 1.4 on 3440x1440 becomes 1.33), even in
    # Scale > Custom. Hyprland accepts any scale with
    # debug.disable_scale_checks (users/ronyu/hypr/rules.lua), so let DMS
    # treat Hyprland like the other compositors. --replace-fail stops the
    # build if a DMS update changes this code.
    package = unstable-pkgs.dux-shell.overrideAttrs (old: {
      preBuild =
        ''
          chmod -R u+w ../quickshell
          substituteInPlace ../quickshell/Common/OutputModel.js \
            --replace-fail 'return compositor !== "hyprland";' 'return true;'
        ''
        + old.preBuild;
      # Because of the patch above, this package is built locally, never
      # downloaded. The CI runner can't sandbox builds, so they run in
      # /nix/var/nix/builds/nix-<pid>-<n>/ instead of /build. These tests then
      # make a Unix socket path over the 108-byte limit and fail with
      # "bind: invalid argument".
      checkFlags = (old.checkFlags or [ ]) ++ [
        "-skip=^TestServerRequest(TimesOutWithoutGreeting|ReportsClosedConnection)$"
      ];
    });
    quickshell.package = unstable-pkgs.quickshell;
    systemd.enable = false;
  };

  programs.hyprland = {
    enable = lib.mkDefault true;
    # Keep the portal in sync with Hyprland.
    package = unstable-pkgs.hyprland;
    portalPackage = unstable-pkgs.xdg-desktop-portal-hyprland;
  };

  # GUI TODO delete?
  programs.dconf.enable = lib.mkDefault true;

  # Allow unfree packages
  nixpkgs.config.allowUnfree = true;

  # Set your time zone.
  time.timeZone = "Asia/Jerusalem";

  # Apps service
  services.flatpak.enable = lib.mkDefault true;

  # Configure mice
  services.ratbagd.enable = true;

  # Kernel boot log large text
  boot.kernelParams = ["fbcon=font:TER16x32"];

  # Configure console keymap
  console = {
    earlySetup = true;
    font = "${pkgs.terminus_font}/share/consolefonts/ter-132n.psf.gz";
    packages = with pkgs; [terminus_font];
    keyMap = "us";
  };

  # Select internationalization properties.
  i18n = let
    LC_Variables = "en_US.UTF-8";
  in {
    defaultLocale = "${LC_Variables}";

    extraLocaleSettings = {
      LC_ADDRESS = "${LC_Variables}";
      LC_IDENTIFICATION = "${LC_Variables}";
      LC_MEASUREMENT = "${LC_Variables}";
      LC_MONETARY = "${LC_Variables}";
      LC_NAME = "${LC_Variables}";
      LC_NUMERIC = "${LC_Variables}";
      LC_PAPER = "${LC_Variables}";
      LC_TELEPHONE = "${LC_Variables}";
      LC_TIME = "${LC_Variables}";
      LC_CTYPE = "${LC_Variables}";
      LC_COLLATE = "${LC_Variables}";
      LC_ALL = "${LC_Variables}";
    };
  };

  # GPG Agent for Yubikey
  programs.gnupg.agent = {
    enable = lib.mkDefault true;
    enableSSHSupport = true;
  };

  # Enable bat
  programs.bat.enable = true;

  # Flyline, a readline replacement, loaded into interactive bash (what the
  # flyline flake's module did; the package is installed above).
  programs.bash.interactiveShellInit = lib.mkAfter ''
    enable -f ${unstable-pkgs.flyline}/lib/libflyline.so flyline
  '';

  system.stateVersion = "25.11";

  nix = {
    settings = {
      auto-optimise-store = true;
      fallback = true;
      keep-outputs = true;
      experimental-features = [
        "nix-command"
        "flakes"
        "impure-derivations"
        "ca-derivations"
      ];
      narinfo-cache-negative-ttl = 60;
      tarball-ttl = 4294967295; # don't re-check a branch/URL that was already fetched: ~136 years
    };
  };

  environment.systemPackages = with pkgs;
    [
      nh
      alejandra
      git-crypt
      attic-client
      waypipe
      # kitty's TERM (xterm-kitty), for root shells (sudo -i) in kitty
      kitty.terminfo
      unstable-pkgs.flyline
    ]
    # DUX's helper programs (see programs.dux-shell)
    ++ lib.optionals config.programs.dux-shell.enable (with unstable-pkgs; [
      dux-gop # system monitoring (formerly dgop)
      matugen # wallpaper-based theming
      cava # audio visualizer
      khal # calendar events
      wtype # clipboard paste
    ]);

  fonts.packages = with pkgs; [
    atkinson-monolegible
    atkinson-hyperlegible-next
    atkinson-hyperlegible-mono
    atkinson-hyperlegible
  ];
}
