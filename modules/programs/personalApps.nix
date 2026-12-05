{
  pkgs,
  unstable-pkgs,
  lib,
  config,
  ...
}: {
  options = {
    personalCloud.enable =
      lib.mkEnableOption "enables personalCloud";
  };

  config = lib.mkIf config.personalCloud.enable {
    environment.systemPackages = with pkgs;
      [
      ]
      ++ (with unstable-pkgs; [
        nextcloud-client
        signal-desktop
        protonmail-desktop
        element-desktop
      ]);
  };
}
