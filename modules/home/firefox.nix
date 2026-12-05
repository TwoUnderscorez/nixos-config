{
  config,
  pkgs,
  unstable-pkgs,
  lib,
  ...
}: {
  options = {
    firefox = {
      enable =
        lib.mkEnableOption "enables firefox";
      isWork = lib.mkOption {
        type = lib.types.bool;
        default = false;
      };
    };
  };

  config = lib.mkIf config.firefox.enable {
    home.packages = lib.mkIf config.firefox.isWork [
      (pkgs.makeDesktopItem {
        name = "FirefoxPersonal";
        desktopName = "Firefox Personal";
        genericName = "Firefox Personal";
        exec = "firefox -P Personal";
        categories = ["Network"];
      })
    ];

    programs.firefox = let
      # Open/save dialogs through the desktop's file picker (xdg portal), like
      # other apps: DMS colors in Mango, KDE's dialog in Plasma. Firefox's
      # built-in GTK dialog follows neither.
      settings."widget.use-xdg-desktop-portal.file-picker" = 1;
    in {
      enable = true;
      package = unstable-pkgs.firefox;
      configPath = ".mozilla/firefox";
      profiles = {
        Personal = {
          name = "Personal";
          id = 0;
          isDefault = !config.firefox.isWork;
          inherit settings;
          search = {
            force = true;
            default = "ddg";
            order = ["ddg" "google"];
          };
        };
        Work = lib.mkIf config.firefox.isWork {
          name = "Work";
          id = 1;
          isDefault = true;
          inherit settings;
          search = {
            force = true;
            default = "ddg";
            order = ["ddg" "google"];
          };
        };
      };
    };
    xdg.mimeApps.defaultApplications = {
      "text/html" = ["firefox.desktop"];
      "text/xml" = ["firefox.desktop"];
      "x-scheme-handler/http" = ["firefox.desktop"];
      "x-scheme-handler/https" = ["firefox.desktop"];
      "application/pdf" = ["firefox.desktop"];
    };
    # stylix.targets.firefox.enable = false;
  };
}
