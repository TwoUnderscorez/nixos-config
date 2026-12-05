{
  pkgs,
  lib,
  config,
  ...
}: let
  username = "printer";
  userName = "Printer User";
  usernameOption = "user-${username}";
in {
  options = {
    "${usernameOption}" = {
      enable =
        lib.mkEnableOption "enables ${usernameOption}";
    };
  };

  config = lib.mkIf config.${usernameOption}.enable {
    sops.secrets."${username}/hashed-password" = {
      sopsFile = ./secrets.yaml;
      key = "hashed-password";
      neededForUsers = true; # decrypted before users are created
    };

    # Define a user account. Don't forget to set a password with ‘passwd’.
    users.users.${username} = {
      isNormalUser = true;
      description = userName;
      extraGroups = ["networkmanager" "wheel"];
      packages = with pkgs; [];
      openssh.authorizedKeys.keys = import ./../ronyu/ssh-keys.nix;
      hashedPasswordFile = config.sops.secrets."${username}/hashed-password".path;
    };

    nix.settings.trusted-users = [
      username
    ];

    home-manager.users.${username} = import ./home.nix;
  };
}
