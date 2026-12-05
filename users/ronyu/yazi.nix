{pkgs, ...}: {
  # TUI file manager. Start it with `y`: when you quit (q), the shell is left
  # in yazi's last directory (Q quits without that). Plain `yazi` can't change
  # the shell's directory.
  programs.yazi = {
    enable = true;
    enableBashIntegration = true;
    # The default depends on home.stateVersion ("yy" before 26.05).
    shellWrapperName = "y";

    # Enter goes into folders and opens files. By default it "opens" folders
    # too, which means $EDITOR.
    plugins.smart-enter = pkgs.yaziPlugins.smart-enter;
    keymap.mgr.prepend_keymap = [
      {
        on = "<Enter>";
        run = "plugin smart-enter";
        desc = "Enter the folder or open the file";
      }
    ];
  };
}
