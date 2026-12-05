{
  pkgs,
  lib,
  config,
  ...
}: {
  options = {
    sshd.enable =
      lib.mkEnableOption "enables sshd";
  };

  config = lib.mkIf config.sshd.enable {
    services.openssh = {
      enable = true;
      ports = [22];
      # Only the key that's backed up in hosts/<host>/ssh-host-key.yaml, which
      # is also the host's sops identity (see modules/services/sops.nix).
      hostKeys = [
        {
          path = "/etc/ssh/ssh_host_ed25519_key";
          type = "ed25519";
        }
      ];
      settings = {
        PasswordAuthentication = false;
        KbdInteractiveAuthentication = false;
        X11Forwarding = false;
        PermitRootLogin = "no";
      };
    };
    networking.firewall.allowedTCPPorts = [
      22
    ];
    security.pam = {
      rssh.enable = true;
      services.sudo.rssh = true;
    };
  };
}
