{
  pkgs,
  lib,
  config,
  ...
}: {
  options = {
    comma.enable =
      lib.mkEnableOption "enables comma";
  };

  config = lib.mkIf config.comma.enable {
    programs.nix-index-database.comma.enable = true;
  };
}
