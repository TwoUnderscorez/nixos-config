{
  pkgs,
  unstable-pkgs,
  lib,
  config,
  ...
}: {
  options = {
    gaming = {
      enable =
        lib.mkEnableOption "enables gaming";
      patchBwrap = lib.mkEnableOption "patch bwrap for Steam VR";
    };
  };

  # https://steamcommunity.com/discussions/forum/1/4328600722523632690/
  config = lib.mkIf config.gaming.enable {
    programs.steam = let
      patchedBwrap = pkgs.bubblewrap.overrideAttrs (o: {
        patches =
          (o.patches or [])
          ++ [
            ./bwrap.patch
          ];
      });
    in {
      enable = true;
      protontricks = {
        enable = true;
        package = unstable-pkgs.protontricks;
      };
      gamescopeSession = {
        enable = false;
      };
      package = lib.mkIf config.gaming.patchBwrap (pkgs.steam.override {
        buildFHSEnv = args: ((pkgs.buildFHSEnv.override {
            bubblewrap = patchedBwrap;
          }) (args
            // {
              extraBwrapArgs = (args.extraBwrapArgs or []) ++ ["--cap-add ALL"];
            }));
      });
      remotePlay.openFirewall = true; # Open ports in the firewall for Steam Remote Play
      dedicatedServer.openFirewall = true; # Open ports in the firewall for Source Dedicated Server
      localNetworkGameTransfers.openFirewall = true; # Open ports in the firewall for Steam Local Network Game Transfers
    };

    environment.systemPackages = with pkgs;
      [
      ]
      ++ (with unstable-pkgs; [
        prismlauncher
        moonlight-qt
      ])
      ++ [
        (pkgs.makeDesktopItem {
          name = "gamescope-steam";
          desktopName = "Steam Gamescope Session";
          genericName = "Steam Gamescope Session";
          exec = ''${unstable-pkgs.gamescope}/bin/gamescope -w 3440 -h 1440 -- ${config.programs.steam.package}/bin/steam %U'';
          categories = [];
        })
      ];

    # services.joycond.enable = true;
  };
}
