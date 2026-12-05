-- Globals
workspaces = 9

-- Autostart
hl.on("hyprland.start", function ()
  -- hl.exec_cmd("dms run")
  hl.exec_cmd("vicinae server")
  -- TODO Not on CLBT
  hl.exec_cmd("qdbus org.kde.kwalletd6 /modules/kwalletd6 open 'Default keyring' '' ''")
  hl.exec_cmd("nextcloud --logdebug --logfile /var/log/nextcloud.log --background")
end)

-- Submodules
-- require("optional")
require("rules")
require("binds")
require("layouts")