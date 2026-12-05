{
  pkgs,
  lib,
  config,
  ...
}: {
  options = {
    networking.enable =
      lib.mkEnableOption "enables networking with network manager";
  };

  config = lib.mkIf config.networking.enable {
    # Enable networking
    networking.networkmanager.enable = lib.mkDefault true;

    # Enable network manager applet
    programs.nm-applet.enable = lib.mkDefault false;

    # Use systemd DNS, which also does mDNS (<host>.local) instead of avahi.
    # mDNS replies are multicast, so they need the port open; without it,
    # .local and reverse lookups hang until they time out. LLMNR is off.
    services.resolved = {
      enable = lib.mkDefault true;
      settings.Resolve = {
        MulticastDNS = true;
        LLMNR = false;
      };
    };
    networking.firewall.allowedUDPPorts = [5353];
  };
}
