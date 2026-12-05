{
  pkgs,
  unstable-pkgs,
  lib,
  config,
  inputs,
  ...
}: let
  wrapKdeApps = apps:
    builtins.map (x: (pkgs.symlinkJoin {
      name = "${x.pname}-custom-env";
      paths = [x];
      buildInputs = [pkgs.makeWrapper];
      postBuild = ''
        wrapProgram $out/bin/${
          if x ? meta.mainProgram
          then x.meta.mainProgram
          else x.pname
        } \
          --set QT_QPA_PLATFORMTHEME kde
      '';
    }))
    apps;
in {
  options = {
    basicGuiUtils.enable =
      lib.mkEnableOption "enables basicGuiUtils";
  };

  config = lib.mkIf config.basicGuiUtils.enable {
    environment.systemPackages = with pkgs;
      [
        solaar
        onlyoffice-desktopeditors
        vlc
        remmina
        yubioath-flutter
        networkmanagerapplet
      ]
      ++ (with pkgs.kdePackages;
        wrapKdeApps [
          # collabora-desktop
          dolphin
          kate
          okular
          dolphin
          kdenlive
          filelight
          partitionmanager
          gwenview
          orca-slicer
        ])
      ++ (with unstable-pkgs; [
        # bitwarden-desktop
        spotify
        brave
      ]);

    # KDE builds its application database (ksycoca) from the XDG vfolder menu
    # rather than by scanning share/applications. Plasma ships only
    # plasma-applications.menu and sets XDG_MENU_PREFIX=plasma- to find it;
    # outside a Plasma session that prefix is unset, so KDE looks for
    # applications.menu, finds none, and indexes zero applications. Dolphin then
    # can't resolve any MIME association and its "Open With" dialog is empty,
    # while xdg-open still works because it reads mimeinfo.cache directly.
    # Expose the same menu under the unprefixed name so every KDE app sees it,
    # however it was launched (this needs no session variable, so it also covers
    # D-Bus-activated services).
    environment.etc."xdg/menus/applications.menu".source = "${pkgs.kdePackages.plasma-workspace}/etc/xdg/menus/plasma-applications.menu";

    services.pcscd.enable = true; # for yubioath-flutter
    # https://support.yubico.com/hc/en-us/articles/4819584884124-Resolving-GPG-s-CCID-conflicts

    # Wireshark
    programs.wireshark = {
      enable = true;
      dumpcap.enable = true;
      package = unstable-pkgs.wireshark;
    };
  };
}
