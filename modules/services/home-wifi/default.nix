{
  lib,
  config,
  ...
}: let
  cfg = config.home-wifi;
in {
  options.home-wifi = {
    enable = lib.mkEnableOption "the home Wi-Fi networks, via wpa_supplicant";
    # Default set in private/settings.nix.
    networks = lib.mkOption {
      type = lib.types.attrsOf lib.types.anything;
      description = ''
        networking.wireless.networks. Passwords come from ./secrets.yaml,
        referenced as `pskRaw = "ext:psk_home"`.
      '';
    };
  };

  config = lib.mkIf cfg.enable {
    # wpa_supplicant variables, one `name=value` per line (e.g. psk_home=...).
    sops.secrets."home-wifi/wpa-secrets" = {
      sopsFile = ./secrets.yaml;
      key = "wpa-secrets";
    };

    networking.wireless = {
      enable = true;
      inherit (cfg) networks;
      secretsFile = config.sops.secrets."home-wifi/wpa-secrets".path;
    };
  };
}
