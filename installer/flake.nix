# The way into the installer (entry.nix), as a flake of its own: a plain
# fetch of this repo has the git-crypt files, the main flake.lock included,
# still encrypted, so the main flake can't be evaluated from it. As root on
# a stock NixOS live ISO:
#
#   sudo nix --extra-experimental-features 'nix-command flakes' \
#     develop 'github:TwoUnderscorez/nixos-config?dir=installer'
#
# It sets up the Yubikey, clones and unlocks the repo, then enters the main
# flake's installer shell (shell.nix). Its own nixpkgs only provides gpg, git
# and ssh for that, so it needn't follow the main flake's.
{
  description = "Way into the installer shell of this NixOS config";

  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.05";

  outputs = {nixpkgs, ...}: let
    system = "x86_64-linux";
  in {
    devShells.${system}.default = import ./entry.nix {pkgs = nixpkgs.legacyPackages.${system};};
  };
}
