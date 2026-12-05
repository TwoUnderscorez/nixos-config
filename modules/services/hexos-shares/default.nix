{
  pkgs,
  lib,
  config,
  ...
}: {
  options.hexos-shares = {
    enable = lib.mkEnableOption "enables hexos-shares";
    # Default set in private/settings.nix.
    host = lib.mkOption {
      type = lib.types.str;
      description = "Address of the HexOS SMB server.";
    };
  };

  config = let
    options = let
      # this line prevents hanging on network split
      automount_opts = "x-systemd.automount,noauto,x-systemd.idle-timeout=60,x-systemd.device-timeout=5s,x-systemd.mount-timeout=5s";
      secret-file = config.sops.secrets."hexos-shares/credentials".path;
    in ["${automount_opts},credentials=${secret-file},noperm,nounix,file_mode=0777,dir_mode=0777"];
    inherit (config.hexos-shares) host;
    fsType = "cifs";
  in
    lib.mkIf config.hexos-shares.enable {
      # mount.cifs credentials file (domain= is optional):
      #   username=<USERNAME>
      #   domain=<DOMAIN>
      #   password=<PASSWORD>
      sops.secrets."hexos-shares/credentials" = {
        sopsFile = ./secrets.yaml;
        key = "credentials";
      };

      environment.systemPackages = [pkgs.cifs-utils];
      fileSystems."/mnt/EmbyLibraries" = {
        device = "//${host}/EmbyLibraries";
        inherit options fsType;
      };
      fileSystems."/mnt/RonHome" = {
        device = "//${host}/RonHome";
        inherit options fsType;
      };
    };
}
