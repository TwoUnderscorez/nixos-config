{
  pkgs,
  lib,
  config,
  ...
}: {
  options = {
    fingerprint.enable =
      lib.mkEnableOption "enables fingerprint";
  };

  config = lib.mkIf config.fingerprint.enable {
    # Fingerprint setup: https://wiki.nixos.org/wiki/Fingerprint_scanner#Login
    ## # Start the driver at boot
    systemd.services.fprintd = {
      wantedBy = ["multi-user.target"];
      serviceConfig.Type = "simple";
    };
    ## Install the driver
    services.fprintd.enable = true;
    ## use google driver module
    services.fprintd.tod.driver = pkgs.libfprint-2-tod1-goodix;
  };
}
