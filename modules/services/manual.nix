{
  pkgs,
  lib,
  config,
  ...
}: {
  options = {
    manual.enable =
      lib.mkEnableOption "enables manual";
  };

  config = lib.mkIf config.manual.enable {
    # manual
    documentation.dev.enable = lib.mkDefault true;
    documentation.man.cache.enable = lib.mkDefault true;
  };
}
