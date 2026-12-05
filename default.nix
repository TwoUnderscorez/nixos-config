# The way into the installer on a stock NixOS live ISO (installer/entry.nix).
# Those have flakes turned off, and classic Nix also doesn't read flake.lock,
# which a plain fetch of this repo has encrypted. As root:
#
#   sudo nix-shell https://yutk.in/nixos-installer
#
# (a redirect to https://github.com/TwoUnderscorez/nixos-config/archive/master.tar.gz)
let
  # Only for gpg, git and ssh. Pinned rather than <nixpkgs>, which a live ISO
  # resolves through flakes or an environment variable sudo drops. The same
  # commit as the main flake.lock, so the installer shell reuses the download.
  nixpkgs = builtins.fetchTarball {
    url = "https://github.com/NixOS/nixpkgs/archive/0dc498bfe49baeb18b0f9891e800b53bb2603193.tar.gz";
    sha256 = "sha256-s/0jq8usZtLVOolYBwmyUmd3JsfAu7w3FU+a0dgMqSY=";
  };
in
  import ./installer/entry.nix {pkgs = import nixpkgs {};}
