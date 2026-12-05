{
  pkgs,
  unstable-pkgs,
  lib,
  config,
  ...
}: {
  options = {
    basicUtils.enable =
      lib.mkEnableOption "enables basicUtils";
  };

  config = lib.mkIf config.basicUtils.enable {
    environment.systemPackages = with pkgs;
      [
        yubikey-manager
        yubikey-touch-detector
        yubikey-personalization
        distrobox
        git
        git-lfs
        inetutils
        lz4
        magic-wormhole-rs
        man-pages
        man-pages-posix
        procps
        usbutils
        wl-clipboard
        unzip
        zip
        pciutils
        coreutils-full
        sysstat
        lm_sensors
        hddtemp
        ydiff
        p7zip
        fuse-7z-ng
        asciinema
        figlet
        hw-probe
        lolcat
        lsd
        toilet
        sysstat
        vbindiff
        net-tools
        ripgrep-all
        fd
      ]
      ++ (with unstable-pkgs; [
        lazygit
      ]);
  };
}
