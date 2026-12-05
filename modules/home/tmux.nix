{
  config,
  pkgs,
  lib,
  ...
}: {
  options = {
    tmux = {
      enable =
        lib.mkEnableOption "enables tmux";
    };
  };

  config = lib.mkIf config.tmux.enable {
    # Tmux terminal multiplexer
    programs.tmux = {
      enable = true;
      terminal = "tmux-256color";
      mouse = true;
      baseIndex = 1;
      historyLimit = 100000000;

      extraConfig = ''
        # set-option -sa terminal-overrides ",xterm*:Tc"

        # bind C-Space send-prefix

        # bind c new-window -c "#{pane_current_path}"

        # bind -r C-j resize-pane -D 15
        # bind -r C-k resize-pane -U 15
        # bind -r C-h resize-pane -L 15
        # bind -r C-l resize-pane -R 15

        # Vim style pane selection
        # bind h select-pane -L
        # bind j select-pane -D
        # bind k select-pane -U
        # bind l select-pane -R

        # Vim style window splitting
        # bind | split-window -hc "#{pane_current_path}"
        # bind - split-window -vc "#{pane_current_path}"

        # Start windows and panes at 1, not 0
        set -g pane-base-index 1
        set-window-option -g pane-base-index 1
        set-option -g renumber-windows on

        # Use Alt-arrow keys without prefix key to switch panes
        bind -n M-Left select-pane -L
        bind -n M-Right select-pane -R
        bind -n M-Up select-pane -U
        bind -n M-Down select-pane -D

        # Shift arrow to switch windows
        bind -n S-Left  previous-window
        bind -n S-Right next-window

        # Shift Alt vim keys to switch windows
        bind -n M-H previous-window
        bind -n M-L next-window

        # Set window name to cwd
        set-option -g status-interval 5
        set-option -g automatic-rename on
        set-option -g automatic-rename-format '#{b:pane_current_path}'

        # set vi-mode
        set-window-option -g mode-keys vi
        # keybindings
        bind-key -T copy-mode-vi v send -X begin-selection
        # bind-key -T copy-mode-vi v send-keys -X begin-selection
        bind-key -T copy-mode-vi V send -X select-line
        bind-key -T copy-mode-vi y send -X copy-pipe-and-cancel 'wl-copy'
        # bind-key -T copy-mode-vi y send-keys -X copy-selection-and-cancel
        bind-key -T copy-mode-vi C-v send-keys -X rectangle-toggle
        set -s copy-command 'wl-copy'
      '';

      plugins = with pkgs.tmuxPlugins; [
        # sensible
        # vim-tmux-navigator
        {
          plugin = pkgs.tmuxPlugins.catppuccin;
          extraConfig = ''
            set -g @catppuccin_flavour 'mocha'
            # set catppuccin to respect tmux window names
            set -g @catppuccin_window_default_text "#W"
            set -g @catppuccin_window_current_text "#W"
            set -g @catppuccin_window_text "#W"
          '';
        }
        # yank
        # {
        #   plugin = pkgs.tmuxPlugins.extrakto;
        #   extraConfig = '''';
        # }
      ];
    };

    # stylix.targets.tmux.enable = false;
  };
}
