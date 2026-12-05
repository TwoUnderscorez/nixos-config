{
  description = "Multi host NixOS configuration with Home Manager";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.05";
    nixpkgs-unstable.url = "github:nixos/nixpkgs/nixpkgs-unstable";

    nixos-hardware.url = "github:NixOS/nixos-hardware";

    disko = {
      url = "github:nix-community/disko";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    nix-index-database = {
      url = "github:nix-community/nix-index-database";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    home-manager = {
      url = "github:nix-community/home-manager/release-26.05";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    plasma-manager = {
      url = "github:nix-community/plasma-manager/trunk";
      inputs.nixpkgs.follows = "nixpkgs";
      inputs.home-manager.follows = "home-manager";
    };

    mango = {
      url = "github:mangowm/mango?ref=0.18.6";
    };

    hyprland = {
      url = "github:hyprwm/Hyprland?ref=v0.55.4";
    };

    dms = {
      url = "github:AvengeMedia/DankMaterialShell/stable";
    };

    vicinae = {
      url = "github:vicinaehq/vicinae";
    };

    flyline = {
      url = "github:HalFrgrd/flyline";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    nixos-raspberrypi = {
      url = "github:nvmd/nixos-raspberrypi/main";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    sops-nix = {
      url = "github:Mic92/sops-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # stylix = {
    #   url = "github:nix-community/stylix/release-25.11";
    #   inputs.nixpkgs.follows = "nixpkgs";
    # };

    private.url = "path:private";
  };

  outputs = {
    self,
    nixpkgs,
    nixos-raspberrypi,
    ...
  } @ inputs: let
    linuxSystem = "x86_64-linux";
    makePkgs = pkgs: sys:
      import pkgs {
        system = sys;
        config = {
          allowUnfree = true;
          permittedInsecurePackages = [
            "qtwebengine-5.15.19"
          ];
        };
        overlays = import ./modules/overlays.nix;
      };

    unstable-pkgs = makePkgs inputs.nixpkgs-unstable linuxSystem;

    # regular computers
    mkHost = name:
      nixpkgs.lib.nixosSystem {
        specialArgs = {inherit inputs unstable-pkgs;};
        modules = [
          ./base.nix
          ./hosts/${name}
        ];
      };

    # Raspberry Pis, deployed with support/rpi-{deploy,sdimage}.sh.
    mkPi = name:
      nixos-raspberrypi.lib.nixosSystem {
        specialArgs = {
          inherit inputs nixos-raspberrypi;
          x86_64-pkgs = makePkgs nixpkgs linuxSystem;
        };
        modules = [
          ./base.nix
          ./hosts/${name}
          "${nixpkgs}/nixos/modules/installer/sd-card/sd-image-aarch64-installer.nix"
        ];
      };

    pcs = ["clbt-ronyu" "ron-desktop" "ron-g15" "ron-laptop" "ron-surface"];
    pis = ["home-pi" "printer-pi"];

    # Offline installer ISO (installer/README.md), for every PC whose SSH
    # host key is backed up in hosts/<host>/ssh-host-key.yaml and that has a
    # disko config.
    mkInstaller = host:
      (nixpkgs.lib.nixosSystem {
        specialArgs.target = self.nixosConfigurations.${host};
        modules = [./installer/iso.nix];
      })
      .config
      .system
      .build
      .isoImage;
    installable = builtins.filter (host:
      builtins.pathExists ./hosts/${host}/ssh-host-key.yaml
      && builtins.pathExists ./hosts/${host}/disko.nix)
    pcs;
  in {
    # nix build .#installer-<host>
    packages.${linuxSystem} =
      nixpkgs.lib.genAttrs' installable (host:
        nixpkgs.lib.nameValuePair "installer-${host}" (mkInstaller host));

    devShells.${linuxSystem} = {
      # Installing a host from a stock live ISO; entered through the small
      # installer flake (installer/flake.nix). See installer/shell.nix.
      installer = import ./installer/shell.nix {pkgs = makePkgs nixpkgs linuxSystem;};

      default = let
        pkgs = makePkgs inputs.nixpkgs linuxSystem;
        hyprland = inputs.hyprland.packages.${pkgs.stdenv.hostPlatform.system}.hyprland;
      in
        pkgs.mkShell {
          buildInputs = with pkgs; [
            git
            git-crypt
            nh
            attic-client
            hyprland
            # secrets: `sops <file>` to edit, ssh-to-age/age for host keys
            sops
            ssh-to-age
            age
          ];
          shellHook = ''
            export HYPRLAND_STUBS=${hyprland}/share/hypr/stubs
          '';
        };
    };

    nixosConfigurations =
      nixpkgs.lib.genAttrs pcs mkHost
      // nixpkgs.lib.genAttrs pis mkPi;
  };
}
