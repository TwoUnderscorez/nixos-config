{
  pkgs,
  lib,
  config,
  ...
}: {
  options = {
    vbox.enable =
      lib.mkEnableOption "enables vbox";
  };

  config = lib.mkIf config.vbox.enable {
    # VirtualBox
    virtualisation.virtualbox.host.enable = true;
    virtualisation.virtualbox.host.enableKvm = true;
    virtualisation.virtualbox.host.addNetworkInterface = false;
  };
}
