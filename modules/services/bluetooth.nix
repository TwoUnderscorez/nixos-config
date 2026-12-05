{
  pkgs,
  lib,
  config,
  ...
}: {
  options = {
    bluetooth.enable =
      lib.mkEnableOption "enables bluetooth";
  };

  config = lib.mkIf config.bluetooth.enable {
    # Bluetooth
    hardware.bluetooth = {
      enable = true;
      powerOnBoot = true; # powers up the default Bluetooth controller on boot
      input = {
        General = {
          ClassicBondedOnly = false;
        };
      };
    };
    services.blueman.enable = true;
  };
}
