{
  inputs,
  pkgs,
  unstable-pkgs,
  lib,
  config,
  hostname,
  ...
}: {
  # Qt apps in the Mango session (the gpg/Yubikey PIN prompt, KWallet's
  # dialogs) use DMS's colors instead of the KDE theme: DMS writes the
  # palette to qt6ct/colors/matugen.conf once qt6ct is installed, and
  # QT_QPA_PLATFORMTHEME=qt6ct (set in the Mango env below, so the Plasma
  # session is unaffected) makes Qt load it.
  # GTK apps get DMS's colors through the adw-gtk3 theme, which DMS copies
  # and recolors (Settings > Theme > GTK & Qt > Apply GTK colors).
  home.packages = [pkgs.kdePackages.qt6ct pkgs.adw-gtk3];
  xdg.configFile."qt6ct/qt6ct.conf".text = ''
    [Appearance]
    color_scheme_path=${config.xdg.configHome}/qt6ct/colors/matugen.conf
    custom_palette=true
    icon_theme=breeze-dark
    standard_dialogs=default
    style=Fusion
  '';

  programs = {
    dank-material-shell = {
      enable = true;
      enableSystemMonitoring = true;
      # dgop.package = unstable-pkgs.dgop;
      quickshell.package = unstable-pkgs.quickshell;
    };
    rofi = {
      enable = true;
      font = "Atkinson Hyperlegible Mono";
      terminal = lib.getExe pkgs.kitty;
    };
  };
  home.file.vicinae-main-config = {
    enable = true;
    force = true;
    target = ".config/vicinae/settings.json";
    text = ''
      {
        "$schema": "https://vicinae.com/schemas/config.json",
        "imports": [
          "./nix.json"
        ]
      }
    '';
  };
  programs.vicinae = {
    enable = true;
    # package = unstable-pkgs.vicinae;
    systemd = {
      enable = false;
      autoStart = false;
    };
    # Setting list: https://github.com/vicinaehq/vicinae/blob/main/extra/config.jsonc
    settings = {
      font = {
        normal = {
          size = 18;
          family = "Atkinson Hyperlegible Next";
          # family = "auto";
        };
      };
      launcher_window = {
        size = {
          width = 1001;
          height = 624;
        };
      };
    };
    # extensions = with inputs.vicinae.packages."${pkgs.stdenv.hostPlatform.system}"; [
    #   (mkVicinaeExtension {
    #     name = "gif-search";
    #     sha256 = "sha256-G7il8T1L+P/2mXWJsb68n4BCbVKcrrtK8GnBNxzt73Q=";
    #     rev = "4d417c2dfd86a5b2bea202d4a7b48d8eb3dbaeb1";
    #   })
    # ];
  };
  wayland.windowManager.mango = {
    enable = true;
    # Also hand the Qt theme to programs started by systemd/D-Bus rather than
    # by Mango: gpg-agent's PIN prompt and KWallet. mkOptionDefault appends
    # to the module's default list instead of replacing it.
    systemd.variables = lib.mkOptionDefault ["QT_QPA_PLATFORMTHEME"];
    # The module only exports systemd.variables from autostart.sh, which it
    # writes only when this is non-empty. gpg-agent may already be running
    # with an older environment (e.g. from a Plasma session); restart it so
    # its PIN prompt gets the Qt theme.
    autostart_sh = ''
      systemctl --user try-restart gpg-agent.service
    '';
    settings =
      {
        env = [
          "WLR_RENDERER,vulkan"
          "QT_QPA_PLATFORMTHEME,qt6ct"
        ];
        exec_once =
          [
            "dms run"
            "vicinae server"
          ]
          ++ (
            if hostname == "clbt-ronyu"
            then []
            else [
              "qdbus org.kde.kwalletd6 /modules/kwalletd6 open 'Default keyring' '' ''"
              "nextcloud --logdebug --logfile /var/log/nextcloud.log --background"
            ]
          );
        exec = [
          "waymon -a"
        ];

        # DMS
        source_optional = "~/.config/mango/optional.conf";

        # Window effect
        blur = 0;
        blur_layer = 0;
        blur_optimized = 1;
        blur_params_num_passes = 2;
        blur_params_radius = 5;
        blur_params_noise = 0.02;
        blur_params_brightness = 0.9;
        blur_params_contrast = 0.9;
        blur_params_saturation = 1.2;

        shadows = 0;
        layer_shadows = 0;
        shadow_only_floating = 1;
        shadows_size = 10;
        shadows_blur = 15;
        shadows_position_x = 0;
        shadows_position_y = 0;
        shadows_color = "0x000000ff";

        border_radius = 6;
        no_radius_when_single = 0;
        focused_opacity = 1.0;
        unfocused_opacity = 1.0;

        # Animation Configuration(support type:zoom,slide)
        # tag_animation_direction: 1-horizontal,0-vertical
        animations = 1;
        layer_animations = 1;
        animation_type_open = "slide";
        animation_type_close = "slide";
        animation_fade_in = 1;
        animation_fade_out = 1;
        tag_animation_direction = 1;
        zoom_initial_ratio = 0.4;
        zoom_end_ratio = 0.8;
        fade_in_begin_opacity = 0.5;
        fade_out_begin_opacity = 0.8;
        animation_duration_move = 500;
        animation_duration_open = 400;
        animation_duration_tag = 350;
        animation_duration_close = 800;
        animation_duration_focus = 0;
        animation_curve_open = "0.46,1.0,0.29,1";
        animation_curve_move = "0.46,1.0,0.29,1";
        animation_curve_tag = "0.46,1.0,0.29,1";
        animation_curve_close = "0.08,0.92,0,1";
        animation_curve_focus = "0.46,1.0,0.29,1";
        animation_curve_opacity_fade_out = "0.5,0.5,0.5,0.5";
        animation_curve_opacity_fade_in = "0.46,1.0,0.29,1";

        # Scroller Layout Setting
        scroller_structs = 20;
        scroller_default_proportion = 0.8;
        scroller_focus_center = 0;
        scroller_prefer_center = 0;
        edge_scroller_pointer_focus = 1;
        scroller_default_proportion_single = 1.0;
        scroller_proportion_preset = "0.5,0.8,1.0";

        # Master-Stack Layout Setting
        new_is_master = 1;
        default_master_factor = 0.55;
        default_master_count = 1;
        smart_gaps = 0;

        # Overview Setting
        hotarea_size = 10;
        enable_hotarea = 1;
        # ov_tab_mode = 0;
        overview_gap_inner = 5;
        overview_gap_outer = 30;

        # Misc
        no_border_when_single = 0;
        axis_bind_apply_timeout = 100;
        focus_on_activate = 1;
        idle_inhibit_ignore_visible = 0;
        sloppy_focus = 0;
        warp_cursor = 1;
        focus_cross_monitor = 0;
        focus_cross_tag = 0;
        enable_floating_snap = 0;
        snap_distance = 30;
        drag_tile_to_tile = 1;

        # keyboard
        repeat_rate = 25;
        repeat_delay = 600;
        numlock_on = 0;
        xkb_rules_layout = "us,il";
        xkb_rules_options = "grp:alt_shift_toggle";

        # Trackpad
        # need relogin to make it apply
        disable_trackpad = 0;
        tap_to_click = 1;
        tap_and_drag = 1;
        drag_lock = 1;
        trackpad_natural_scrolling = 0;
        # disable_while_typing = 1;
        # left_handed = 0;
        # middle_button_emulation = 0;
        swipe_min_threshold = 1;

        # mouse
        # need relogin to make it apply
        mouse_natural_scrolling = 0;
        mouse_accel_profile = 0;
        cursor_size = 32;

        # Appearance
        gap_inner_horizontal = 5;
        gap_inner_vertical = 5;
        gap_outer_horizontal = 10;
        gap_outer_vertical = 10;
        scratchpad_width_ratio = 0.8;
        scratchpad_height_ratio = 0.9;
        border_px = 4;
        root_color = "0x201b14ff";
        border_color = "0x444444ff";
        focus_color = "0xc9b890ff";
        maximized_screen_color = "0x89aa61ff";
        urgent_color = "0xad401fff";
        scratchpad_color = "0x516c93ff";
        global_color = "0xb153a7ff";
        overlay_color = "0x14a57cff";

        # layout support:
        # tile,scroller,grid,deck,monocle,center_tile,vertical_tile,vertical_scroller
        tag_rule = [
          "id:1,layout_name:scroller"
          "id:2,layout_name:scroller"
          "id:3,layout_name:scroller"
          "id:4,layout_name:scroller"
          "id:5,layout_name:scroller"
          "id:6,layout_name:scroller"
          "id:7,layout_name:scroller"
          "id:8,layout_name:scroller"
          "id:9,layout_name:scroller"
        ];
      }
      # Key Bindings
      # key name refer to `xev` or `wev` command output,
      # mod keys name: super,ctrl,alt,shift,none
      # reload config
      // (let
        MOD = "SUPER";
      in {
        bind = [
          "${MOD}+SHIFT,r,reload_config"

          # Switch keyboard layout / language
          # "ALT,Shift_L,switch_keyboard_layout"

          # menu and terminal
          "${MOD},Return,spawn,${lib.getExe pkgs.kitty}"
          # drop-down terminal; the same key hides/shows it again
          "${MOD},BackSpace,spawn,${lib.getExe' pkgs.kitty "kitten"} quick-access-terminal"

          # vicinae V
          "${MOD},space,spawn,vicinae open"
          "${MOD}+ALT,space,spawn,vicinae deeplink vicinae://launch/system/run"
          "${MOD},v,spawn,vicinae deeplink vicinae://launch/clipboard/history"
          "${MOD},period,spawn,vicinae deeplink vicinae://launch/core/search-emojis"
          "alt,tab,spawn,vicinae deeplink vicinae://launch/wm/switch-windows"

          # DMS V
          "${MOD}+ALT,L,spawn,dms ipc lock lock"
          "${MOD},Pause,spawn,dms ipc settings open"
          "${MOD},n,spawn,dms ipc notepad toggle"
          "${MOD}+SHIFT,n,spawn,dms ipc notepad toggleExpand"
          "${MOD}+ALT,n,spawn,dms ipc notepad toggleExpand"
          "${MOD}+CTRL,n,spawn,dms ipc notepad toggleExpand"

          # Media controls V
          "NONE,XF86AudioPlay,spawn,dms ipc mpris playPause"
          "NONE,XF86AudioNext,spawn,dms ipc mpris next"
          "NONE,XF86AudioPrev,spawn,dms ipc mpris previous"
          "NONE,XF86AudioStop,spawn,dms ipc mpris stop"
          "NONE,XF86AudioRaiseVolume,spawn,dms ipc audio increment 3"
          "NONE,XF86AudioLowerVolume,spawn,dms ipc audio decrement 3"
          "NONE,XF86AudioMute,spawn,dms ipc audio mute"

          # screenshot V
          "NONE,Print,spawn_shell,${lib.getExe pkgs.slurp} | ${lib.getExe pkgs.grim} -g - - | ${lib.getExe pkgs.swappy} -f -"
          "CTRL,Print,spawn_shell,${lib.getExe pkgs.grim} - | ${lib.getExe pkgs.swappy} -f -"
          # Magnifier V
          "${MOD},backslash,spawn,${lib.getExe pkgs.hyprmagnifier} --size 2000x1000"

          # exit V
          "${MOD}+SHIFT,q,quit"
          "${MOD},q,killclient,"

          # Lock

          # Scroller stack V
          "${MOD},grave,focusstack,next"
          "${MOD},w,scroller_stack,up"
          "${MOD},s,scroller_stack,down"
          "${MOD},a,scroller_stack,left"
          "${MOD},d,scroller_stack,right"

          # switch window focus
          "${MOD},Left,focusdir,left"
          "${MOD},Right,focusdir,right"
          "${MOD},Up,focusdir,up"
          "${MOD},Down,focusdir,down"
          "${MOD},h,focusdir,left"
          "${MOD},l,focusdir,right"
          "${MOD},k,focusdir,up"
          "${MOD},j,focusdir,down"

          # swap window V
          "${MOD}+SHIFT,Up,exchange_client,up"
          "${MOD}+SHIFT,Down,exchange_client,down"
          "${MOD}+SHIFT,Left,exchange_client,left"
          "${MOD}+SHIFT,Right,exchange_client,right"
          "${MOD}+SHIFT,k,exchange_client,up"
          "${MOD}+SHIFT,j,exchange_client,down"
          "${MOD}+SHIFT,h,exchange_client,left"
          "${MOD}+SHIFT,l,exchange_client,right"

          # switch window status
          "${MOD},g,toggleglobal,"
          "${MOD},Tab,togglejump,"
          "${MOD},Escape,togglefloating," # V
          "${MOD},f,togglemaximizescreen,"
          "${MOD}+SHIFT+CTRL,f,togglefullscreen,"
          "${MOD}+SHIFT,f,togglefakefullscreen,"
          "${MOD},i,minimized,"
          "${MOD},o,toggleoverlay,"
          "${MOD}+SHIFT,i,restore_minimized"
          "${MOD},z,toggle_scratchpad"

          # scroller layout
          "${MOD}+SHIFT,x,set_proportion,1.0"
          "${MOD},x,switch_proportion_preset,"

          # switch layout
          "${MOD},Home,setlayout,scroller"
          "${MOD},End,setlayout,vertical_scroller"
          "${MOD},Insert,setlayout,center_tile"
          "${MOD},Delete,setlayout,tile"

          # tag switch V
          "${MOD},Prior,viewtoleft_have_client,1"
          "${MOD},Next,viewtoright_have_client,1"
          "${MOD}+CTRL,comma,viewtoleft_have_client,1"
          "${MOD}+CTRL,period,viewtoright_have_client,1"
          "${MOD}+ALT,Prior,tagtoleft,0"
          "${MOD}+ALT,Next,tagtoright,0"
          "${MOD}+CTRL+ALT,comma,tagtoleft,0"
          "${MOD}+CTRL+ALT,period,tagtoright,0"

          "${MOD},1,view,1,1"
          "${MOD},2,view,2,1"
          "${MOD},3,view,3,1"
          "${MOD},4,view,4,1"
          "${MOD},5,view,5,1"
          "${MOD},6,view,6,1"
          "${MOD},7,view,7,1"
          "${MOD},8,view,8,1"
          "${MOD},9,view,9,1"
          "${MOD}+CTRL,1,view,1,0"
          "${MOD}+CTRL,2,view,2,0"
          "${MOD}+CTRL,3,view,3,0"
          "${MOD}+CTRL,4,view,4,0"
          "${MOD}+CTRL,5,view,5,0"
          "${MOD}+CTRL,6,view,6,0"
          "${MOD}+CTRL,7,view,7,0"
          "${MOD}+CTRL,8,view,8,0"
          "${MOD}+CTRL,9,view,9,0"

          # tag: move client to the tag and focus it
          "${MOD}+SHIFT,1,tag,1,1"
          "${MOD}+SHIFT,2,tag,2,1"
          "${MOD}+SHIFT,3,tag,3,1"
          "${MOD}+SHIFT,4,tag,4,1"
          "${MOD}+SHIFT,5,tag,5,1"
          "${MOD}+SHIFT,6,tag,6,1"
          "${MOD}+SHIFT,7,tag,7,1"
          "${MOD}+SHIFT,8,tag,8,1"
          "${MOD}+SHIFT,9,tag,9,1"

          # monitor switch
          "${MOD}+CTRL,Left,focusmon,left"
          "${MOD}+CTRL,Right,focusmon,right"
          "${MOD}+CTRL,Up,focusmon,up"
          "${MOD}+CTRL,Down,focusmon,down"
          "${MOD}+CTRL+SHIFT,Left,tagmon,left"
          "${MOD}+CTRL+SHIFT,Right,tagmon,right"
          "${MOD}+CTRL+SHIFT,Up,tagmon,up"
          "${MOD}+CTRL+SHIFT,Down,tagmon,down"
          "${MOD}+CTRL,h,focusmon,left"
          "${MOD}+CTRL,l,focusmon,right"
          "${MOD}+CTRL,k,focusmon,up"
          "${MOD}+CTRL,j,focusmon,down"
          "${MOD}+CTRL+SHIFT,h,tagmon,left"
          "${MOD}+CTRL+SHIFT,l,tagmon,right"
          "${MOD}+CTRL+SHIFT,k,tagmon,up"
          "${MOD}+CTRL+SHIFT,j,tagmon,down"

          "${MOD},R,setkeymode,resize" # see key_mode.resize below

          # gaps
          # "ALT+SHIFT,X,incgaps,1"
          # "ALT+SHIFT,Z,incgaps,-1"
          # "ALT+SHIFT,R,togglegaps"

          # movewin
          # "CTRL+SHIFT,Up,movewin,+0,-50"
          # "CTRL+SHIFT,Down,movewin,+0,+50"
          # "CTRL+SHIFT,Left,movewin,-50,+0"
          # "CTRL+SHIFT,Right,movewin,+50,+0"

          # resizewin
          # "CTRL+ALT,Up,resizewin,+0,-50"
          # "CTRL+ALT,Down,resizewin,+0,+50"
          # "CTRL+ALT,Left,resizewin,-50,+0"
          # "CTRL+ALT,Right,resizewin,+50,+0"
          # "CTRL+ALT,k,resizewin,+0,-50"
          # "CTRL+ALT,j,resizewin,+0,+50"
          # "CTRL+ALT,h,resizewin,-50,+0"
          # "CTRL+ALT,l,resizewin,+50,+0"
        ];

        # Mouse Button Bindings V
        mousebind = [
          "${MOD},btn_left,moveresize,curmove"
          "${MOD},btn_middle,togglemaximizescreen,0"
          "${MOD},btn_right,moveresize,curresize"
        ];

        # Axis Bindings X
        axisbind = [
          "${MOD},UP,resizewin,+0,-50"
          "${MOD},DOWN,resizewin,+0,+50"
          "${MOD},RIGHT,resizewin,-50,+0"
          "${MOD},LEFT,resizewin,+50,+0"
        ];

        # Arrow keys resize the focused window until Escape.
        key_mode.resize.bind = [
          "NONE,Up,resizewin,+0,-20"
          "NONE,Down,resizewin,+0,+20"
          "NONE,Left,resizewin,-20,0"
          "NONE,Right,resizewin,+20,0"
          "NONE,Escape,setkeymode,default"
        ];

        # Handle laptop lid
        switchbind = [
          "lid_on,spawn,waymon -a"
          "lid_off,spawn,waymon -a"
        ];
      })
      // {
        # layer rule
        layer_rule = [
          "animation_type_open:zoom,layer_name:rofi"
          "animation_type_close:zoom,layer_name:rofi"
        ];
      }
      // (let
      in {
        window_rule = [
          "title:Okta Verify,width:500,no_size_hint:0"
        ];
      });
  };
}
