{
  pkgs,
  lib,
  config,
  ...
}: let
  username = "ronyu";
  userName = "Ron Yutkin";
  usernameOption = "user-${username}";
in {
  options = {
    "${usernameOption}" = {
      enable =
        lib.mkEnableOption "enables ${usernameOption}";
      isWork = lib.mkOption {
        type = lib.types.bool;
        default = false;
      };
    };
  };

  config = lib.mkIf config.${usernameOption}.enable {
    # Define a user account. Don't forget to set a password with ‘passwd’.
    users.users.${username} = {
      isNormalUser = true;
      description = userName;
      extraGroups = ["networkmanager" "wheel" "input" "wireshark"];
      packages = with pkgs; [];
      openssh.authorizedKeys.keys = import ./ssh-keys.nix;
    };

    nix.settings.trusted-users = [
      username
    ];

    home-manager.users.${username} = import ./home.nix;
  };
}
