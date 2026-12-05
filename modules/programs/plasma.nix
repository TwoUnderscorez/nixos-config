{
  pkgs,
  lib,
  config,
  ...
}: {
  options = {
    plasma.enable =
      lib.mkEnableOption "enables plasma";
  };

  config = lib.mkIf config.plasma.enable {
    # KDE Plasma
    services.displayManager.sddm.enable = true;
    services.displayManager.sddm.wayland.enable = true;
    services.desktopManager.plasma6.enable = true;
  };
}
