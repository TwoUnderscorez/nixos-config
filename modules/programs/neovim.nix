{
  pkgs,
  lib,
  config,
  ...
}: {
  options = {
    neovim.enable =
      lib.mkEnableOption "enables neovim";
  };

  config = lib.mkIf config.neovim.enable {
    # Neovim
    programs.neovim.enable = true;
    programs.neovim.vimAlias = true;
    programs.neovim.viAlias = true;
    programs.neovim.configure = {
      # Reopen files at close location
      customRC = ''
        set clipboard+=unnamedplus
        au BufReadPost * if line("'\"") >= 1 && line("'\"") <= line("$") && &ft !~# 'commit' | exe "normal! g`\"" | endif
      '';
    };
    programs.neovim.defaultEditor = true;
  };
}
