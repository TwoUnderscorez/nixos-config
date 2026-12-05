{
  pkgs,
  lib,
  config,
  ...
}: {
  options = {
    containerization.enable =
      lib.mkEnableOption "enables containerization";
  };

  config = lib.mkIf config.containerization.enable {
    # Podman
    virtualisation.podman = {
      enable = true;
      dockerCompat = true;
    };
    environment.systemPackages = with pkgs; [
      dive # look into docker image layers
      podman-tui # status of containers in the terminal
      docker-compose # start group of containers for dev
      docker-compose
    ];
  };
}
