{pkgs, ...}: {
  programs.kitty = {
    enable = true;
    font = {
      size = 14;
      name = "Atkinson Hyperlegible Mono";
      package = pkgs.atkinson-hyperlegible-mono;
    };
    # Prompt marking: jump between prompts, view a command's output, new
    # windows in the current directory, notifications (see below).
    shellIntegration.enableBashIntegration = true;
    # `git difftool` shows diffs in kitten diff: side by side, syntax
    # highlighted, and it renders changed images.
    enableGitIntegration = true;

    settings = {
      scrollback_lines = 20000;
      # ctrl+shift+h pages through the scrollback in less; this keeps up to
      # 64 MB of older output for it beyond scrollback_lines.
      scrollback_pager_history_size = 64;
      # Desktop notification when a command that ran 10s+ finishes while you
      # are looking at another window.
      notify_on_cmd_finish = "unfocused 10";
    };

    keybindings = {
      # Open new windows/tabs in the current window's directory.
      "ctrl+shift+enter" = "new_window_with_cwd";
      "ctrl+shift+t" = "new_tab_with_cwd";
      "ctrl+shift+n" = "new_os_window_with_cwd";
    };
  };

  # Most machines outside this repo (servers, devices, Android) don't know
  # kitty's TERM, xterm-kitty, and programs there fail with "unknown
  # terminal". SSH and adb sessions get a TERM every system knows instead;
  # local programs keep xterm-kitty and its features. For a remote session
  # with all of kitty's features, use `kitten ssh` (copies the terminfo over).
  programs.bash.initExtra = ''
    if [[ $TERM == xterm-kitty ]]; then
      ssh() { TERM=xterm-256color command ssh "$@"; }
      adb() { TERM=xterm-256color command adb "$@"; }
    fi
  '';

  # Clickable rg results (see open-actions.conf below), the same links as
  # `kitten hyperlinked-grep`. rg adds them only when printing to a terminal,
  # so piped output stays plain.
  programs.ripgrep.arguments = ["--hyperlink-format=kitty"];

  # What clicking a file link does (Ctrl+Shift+click, or ctrl+shift+p then y),
  # e.g. the results of `kitten hyperlinked-grep`: open it in $EDITOR over the
  # current window, at the line if the link has one (file:///path#42).
  xdg.configFile."kitty/open-actions.conf".text = ''
    protocol file
    fragment_matches [0-9]+
    action launch --type=overlay --cwd=current -- ''${EDITOR} +''${FRAGMENT} -- ''${FILE_PATH}

    protocol file
    mime text/*
    action launch --type=overlay --cwd=current -- ''${EDITOR} -- ''${FILE_PATH}
  '';
}
