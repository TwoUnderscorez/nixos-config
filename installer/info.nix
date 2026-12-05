# What install.sh needs to know about a host, given its NixOS config.
config: let
  inherit (builtins) attrNames concatMap filter head match;
  offsets = concatMap (p: let
    m = match "resume_offset=([0-9]+)" p;
  in
    if m == null
    then []
    else m)
  config.boot.kernelParams;
in {
  resumeOffset =
    if offsets == []
    then null
    else head offsets;
  swapFiles = map (d: d.device) config.swapDevices;
  # The disks disko erases.
  disks =
    if config ? disko
    then map (d: d.device) (builtins.attrValues config.disko.devices.disk)
    else [];
  substituters = config.nix.settings.substituters;
  trustedPublicKeys = config.nix.settings.trusted-public-keys;
  users = filter (n: config.users.users.${n}.isNormalUser) (attrNames config.users.users);
}
