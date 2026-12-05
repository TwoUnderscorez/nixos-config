{
  pkgs,
  lib,
  config,
  ...
}: {
  options = {
    nix-ld.enable =
      lib.mkEnableOption "enables nix-ld";
  };

  config = lib.mkIf config.nix-ld.enable {
    # nix-ld
    programs.nix-ld = let
      libs = with pkgs; [
        alsa-lib
        at-spi2-atk
        at-spi2-core
        cairo
        curl
        dbus
        expat
        fontconfig
        freetype
        fuse3
        gdk-pixbuf
        glib
        gtk3
        icu
        libGL
        libappindicator-gtk3
        libdrm
        libglvnd
        libkrb5
        libnotify
        libpulseaudio
        libsForQt5.qtbase
        libsecret
        libunwind
        libusb1
        libuuid
        libxkbcommon
        libxml2
        lz4
        mesa
        nspr
        nss
        openssl
        pango
        pipewire
        stdenv.cc.cc
        systemd
        libxcb
        libxcb-wm
        libICE
        libSM
        libX11
        libXau
        libXext
        libXi
        libXrender
        xcbutilimage
        xcbutilkeysyms
        xcbutilrenderutil
        zlib
      ];
    in {
      enable = true;
      package = pkgs.nix-ld;
      libraries = libs;
    };

    environment.systemPackages = with pkgs; [
      nix-ld
    ];
  };
}
