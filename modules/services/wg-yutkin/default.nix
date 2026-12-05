{
  pkgs,
  lib,
  config,
  ...
}: let
  iface-name = "wg-yutkin";
in {
  # Defaults for the address options are set in private/settings.nix.
  options."${iface-name}" = with lib; {
    enable = mkEnableOption "enables ${iface-name}";
    address = mkOption {
      type = types.listOf types.str;
      description = "Addresses of this peer inside the tunnel.";
    };
    dns = mkOption {
      type = types.listOf types.str;
      description = "DNS servers to use while the tunnel is up.";
    };
    allowedIPs = mkOption {
      type = types.listOf types.str;
      description = "Subnets routed through the tunnel.";
    };
    endpoint = mkOption {
      type = types.str;
      description = "host:port of the WireGuard server.";
    };
  };

  config = let
    cfg = config."${iface-name}";
  in lib.mkIf cfg.enable {
    sops.secrets = {
      "${iface-name}/private-key" = {
        sopsFile = ./secrets.yaml;
        key = "private-key";
      };
      "${iface-name}/pre-shared-key" = {
        sopsFile = ./secrets.yaml;
        key = "pre-shared-key";
      };
    };

    networking.firewall = {
      allowedUDPPorts = [51820]; # Clients and peers can use the same port, see listenport
    };

    networking.wg-quick.interfaces = {
      "${iface-name}" = {
        inherit (cfg) address dns;
        postUp = "resolvectl domain ${iface-name} yutk.in";
        privateKeyFile = config.sops.secrets."${iface-name}/private-key".path;
        autostart = false;

        peers = [
          {
            publicKey = "Ag0QB0r3t0xBr+JniLNtG7IthIU46nBlnDIEnFV3vxI=";
            presharedKeyFile = config.sops.secrets."${iface-name}/pre-shared-key".path;
            inherit (cfg) allowedIPs endpoint;
            persistentKeepalive = 0;
          }
        ];
      };
    };

    environment.systemPackages = [
      (pkgs.writeShellApplication {
        name = "${iface-name}";
        text = ''
          systemctl "$1" wg-quick-${iface-name}.service
        '';
      })
    ];
  };
}
