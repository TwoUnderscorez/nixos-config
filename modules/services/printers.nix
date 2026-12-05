{
  pkgs,
  lib,
  config,
  ...
}: {
  options = {
    printers.enable =
      lib.mkEnableOption "enables printers";
  };

  config = lib.mkIf config.printers.enable {
    services.printing = {
      enable = true;
      drivers = with pkgs; [
        mfcj4540dw
      ];
    };
  };
}
