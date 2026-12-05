{
  config,
  pkgs,
  ...
}: {
  imports = [
    ../../modules/home
  ];

  # home.username and home.homeDirectory are set by Home Manager's NixOS
  # module from users.users.<name>.
  home.stateVersion = "25.11";

  programs.home-manager.enable = true;
}
