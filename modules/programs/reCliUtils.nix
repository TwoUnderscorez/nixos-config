{
  pkgs,
  lib,
  config,
  ...
}: {
  options = {
    reCliUtils.enable =
      lib.mkEnableOption "enables reCliUtils";
  };

  config = lib.mkIf config.reCliUtils.enable {
    environment.systemPackages = with pkgs; [
      file
      moreutils
      binutils
      binwalk
      unixtools.xxd
      imhex
      cyberchef
      iw
      wirelesstools
    ];
  };
}
