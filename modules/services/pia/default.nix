{
  pkgs,
  lib,
  config,
  ...
}: {
  options = {
    pia.enable =
      lib.mkEnableOption "enables pia";
  };

  config = lib.mkIf config.pia.enable {
    # username and password on two lines, as openvpn's auth-user-pass expects
    sops.secrets."pia/auth" = {
      sopsFile = ./secrets.yaml;
      key = "auth";
    };

    services.openvpn.servers = let
      profiles = pkgs.fetchzip {
        url = "https://www.privateinternetaccess.com/openvpn/openvpn.zip";
        stripRoot = false;
        hash = "sha256-mhXV2CF8G7dAkXY9KI7g2qSOlxUzyqgJlidL1At46GU=";
      };
      profileFiles = lib.attrsets.mapAttrsToList (n: v: n) (builtins.readDir profiles);
      profilesConfigs =
        builtins.map (x: {
          name = "pia_" + (lib.strings.replaceString ".ovpn" "" x);
          value = {
            config = ''config ${profiles}/${x} '';
            authUserPass = config.sops.secrets."pia/auth".path;
            autoStart = false;
          };
        })
        profileFiles;
    in
      builtins.listToAttrs profilesConfigs;

    networking.networkmanager.plugins = with pkgs; [
      networkmanager-openvpn
    ];
  };
}
