{
  pkgs,
  lib,
  config,
  ...
}: {
  options = {
    ups.aviem.enable =
      lib.mkEnableOption "enables ups";
  };

  config = lib.mkIf config.ups.aviem.enable {
    sops.secrets."ups/password" = {
      sopsFile = ./secrets.yaml;
      key = "password";
    };

    power.ups = {
      enable = true;
      mode = "standalone";
      # section: The upsd UPS declarations: ups.conf
      # this UPS device is named ups1.
      ups."ups1" = {
        description = "Aviem Systems";

        # run nut-scanner -U or from https://networkupstools.org/stable-hcl.html
        driver = "usbhid-ups";

        # usbhid-ups driver always use value "auto"
        port = "auto";

        directives = [
          # "Restore power on AC" BIOS option needs power to be cut a few seconds to work;
          # this is achieved by the offdelay and ondelay directives.

          # in the last stages of system shutdown, "upsdrvctl shutdown" is called to tell UPS that
          # after offdelay seconds, the UPS power must be cut, even if
          # wall power returns.

          # There is a danger that the system will take longer than the default 20 seconds to shut down.
          # If that were to happen, the UPS shutdown would provoke a brutal system crash.
          # We adjust offdelay, to solve this issue.
          # "offdelay = 60"

          # UPS power is now cut regardless of wall power.  After (ondelay minus offdelay) seconds,
          # if wall power returns, turn on UPS power.  The system has now been disconnected for a minimum of (ondelay minus offdelay) seconds,
          # "Restore power on AC" should now power on the system.
          # For reasons described above, ondelay value must be larger than offdelay value.
          # We adjust ondelay, to ensure Restore power on AC option returns to Power Disconnected state.
          # "ondelay = 70"

          # set value for battery.charge.low,
          # upsmon initiate shutdown once this threshold is reached.
          "lowbatt = 50"

          # ignore it if the UPS reports a low battery condition
          # without this, system will shutdown only when ups reports lb,
          # not respecting lowbatt option
          "ignorelb"

          # Aviem's UPS doesn't report a low battery condition which results
          # in an error when setting "ignorelb", but not setting it doesn't
          # trigger the shutdown. To fix this, make upsd think that the UPS
          # does in fact set a low battery condition.
          "override.battery.charge.low = 50"
        ];
      };

      upsd = {
        listen = [
          {
            address = "127.0.0.1";
            port = 3493;
          }
          {
            address = "::1";
            port = 3493;
          }
        ];
      };

      users."nut-admin" = {
        passwordFile = config.sops.secrets."ups/password".path;
        upsmon = "primary";
      };

      upsmon.monitor."ups1" = {
        system = "ups1@localhost";
        powerValue = 1;
        user = "nut-admin";
        passwordFile = config.sops.secrets."ups/password".path;
        type = "primary";
      };

      upsmon.settings = {
        # This configuration file declares how upsmon is to handle
        # NOTIFY events.

        # POWERDOWNFLAG and SHUTDOWNCMD is provided by NixOS default
        # values

        SHUTDOWNCMD = "${pkgs.systemd}/bin/systemctl hibernate";

        # values provided by ConfigExamples 3.0 book
        NOTIFYMSG = [
          ["ONLINE" ''"UPS %s: On line power."'']
          ["ONBATT" ''"UPS %s: On battery."'']
          ["LOWBATT" ''"UPS %s: Battery is low."'']
          ["REPLBATT" ''"UPS %s: Battery needs to be replaced."'']
          ["FSD" ''"UPS %s: Forced shutdown in progress."'']
          ["SHUTDOWN" ''"Auto logout and shutdown proceeding."'']
          ["COMMOK" ''"UPS %s: Communications (re-)established."'']
          ["COMMBAD" ''"UPS %s: Communications lost."'']
          ["NOCOMM" ''"UPS %s: Not available."'']
          ["NOPARENT" ''"upsmon parent dead, shutdown impossible."'']
        ];
        NOTIFYFLAG = [
          ["ONLINE" "EXEC+WALL+SYSLOG"]
          ["ONBATT" "EXEC+WALL+SYSLOG"]
          ["LOWBATT" "EXEC+WALL+SYSLOG"]
          ["REPLBATT" "EXEC+WALL+SYSLOG"]
          ["FSD" "EXEC+WALL+SYSLOG"]
          ["SHUTDOWN" "EXEC+WALL+SYSLOG"]
          ["COMMOK" "EXEC+WALL+SYSLOG"]
          ["COMMBAD" "EXEC+WALL+SYSLOG"]
          ["NOCOMM" "EXEC+WALL+SYSLOG"]
          ["NOPARENT" "EXEC+WALL+SYSLOG"]
        ];
        NOTIFYCMD = "${./ups-notify.sh}";
        # every RBWARNTIME seconds, upsmon will generate a replace
        # battery NOTIFY event
        RBWARNTIME = 216000;
        # every NOCOMMWARNTIME seconds, upsmon will generate a UPS
        # unreachable NOTIFY event
        NOCOMMWARNTIME = 300;
        # after sending SHUTDOWN NOTIFY event to warn users, upsmon
        # waits FINALDELAY seconds long before executing SHUTDOWNCMD
        # Some UPS's don't give much warning for low battery and will
        # require a value of 0 here for aq safe shutdown.
        FINALDELAY = 30;
      };
    };

    # Allow nut to write to all ttys to send notifications
    users.groups = {
      tty.members = ["nutmon"];
      dialout.members = ["nutmon"];
    };
  };
}
