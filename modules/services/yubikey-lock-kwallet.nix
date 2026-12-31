# Close KWallet's wallets when a YubiKey is unplugged. The wallets are
# encrypted with the YubiKey's GPG key, so they stay locked until it's back.
{
  pkgs,
  lib,
  config,
  ...
}: let
  cfg = config.yubikey-lock-kwallet;
in {
  options = {
    yubikey-lock-kwallet = {
      enable = lib.mkEnableOption "closing KWallet's wallets when a YubiKey is removed";
      user = lib.mkOption {
        type = lib.types.str;
        default = "ronyu";
        description = "User whose wallets are closed.";
      };
    };
  };

  config = lib.mkIf cfg.enable {
    # udev runs as root, outside the user's session, so it asks the user's
    # systemd to start the service below. PRODUCT is "vendor/product/version"
    # from the kernel; 1050 is Yubico. --no-block: udev kills slow commands.
    services.udev.extraRules = ''
      ACTION=="remove", SUBSYSTEM=="usb", ENV{DEVTYPE}=="usb_device", ENV{PRODUCT}=="1050/*", RUN+="${pkgs.systemd}/bin/systemctl --user --machine=${cfg.user}@ --no-block start yubikey-lock-kwallet.service"
    '';

    systemd.user.services.yubikey-lock-kwallet = {
      description = "Close KWallet's wallets (YubiKey removed)";
      serviceConfig.Type = "oneshot";
      path = [pkgs.systemd];
      # Since KWallet 6.x the secrets live in ksecretd (a Secret Service);
      # kwalletd only fronts it, and its closeAllWallets just disconnects
      # apps while ksecretd keeps the wallet unlocked in memory, so it reopened
      # without the YubiKey. Locking the collections in ksecretd drops the
      # decrypted data. Only if the services run: calling them would start them.
      script = ''
        if busctl --user status org.kde.kwalletd6 >/dev/null 2>&1; then
          busctl --user call org.kde.kwalletd6 /modules/kwalletd6 org.kde.KWallet closeAllWallets
        fi
        if busctl --user status org.kde.ksecretd >/dev/null 2>&1; then
          # "ao 1 "/org/freedesktop/secrets/collection/kdewallet"" -> Lock's arguments
          collections=$(busctl --user get-property org.kde.ksecretd /org/freedesktop/secrets \
            org.freedesktop.Secret.Service Collections | tr -d '"')
          busctl --user call org.kde.ksecretd /org/freedesktop/secrets \
            org.freedesktop.Secret.Service Lock $collections
        fi
      '';
    };
  };
}
