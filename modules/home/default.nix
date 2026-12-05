{
  pkgs,
  lib,
  config,
  ...
}: {
  # Imported by home.nix
  imports = [
    ./firefox.nix
    ./tmux.nix
    ./zed.nix
    ./pi.nix
  ];
}
