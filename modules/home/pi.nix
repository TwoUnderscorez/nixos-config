{
  pkgs,
  unstable-pkgs,
  lib,
  config,
  ...
}: let
  cfg = config.pi-coding-agent;
  configDir = ".pi";

  # programs.mcp servers in pi's mcp.json format. pi runs a value starting
  # with "!" as a shell command, so secret files are read when pi starts.
  # headersHelper is Claude Code's; give pi the same header as a "!" command.
  mcpServers = lib.mapAttrs (_: server:
    lib.hm.mcp.transformMcpServer {
      inherit server;
      exclude = ["headersHelper"];
      mkFileRef = path: "!cat ${lib.escapeShellArg path}";
    })
  config.programs.mcp.servers;

  # A profile's skills, copied into one directory so pi's skill discovery
  # doesn't have to follow symlinks.
  skillsDir = name: skills:
    pkgs.runCommand "pi-profile-${name}-skills" {} (
      ''
        mkdir $out
      ''
      + lib.concatStrings (lib.mapAttrsToList (skill: src: ''
          cp -rL ${src} $out/${skill}
        '')
        skills)
    );

  profileType = lib.types.submodule ({name, ...}: {
    options = {
      name = lib.mkOption {
        type = lib.types.str;
        default = name;
        readOnly = true;
        description = "The profile's name, for --profile and /profile.";
      };
      description = lib.mkOption {
        type = lib.types.str;
        default = "";
        description = "Shown in the /profile picker.";
      };
      detect = lib.mkOption {
        type = lib.types.listOf lib.types.str;
        default = [];
        example = ["Cargo.toml" "*.c" "Cargo.toml:slint"];
        description = ''
          Files that turn this profile on automatically when found in the working
          directory or a parent, up to the git root: a file name, "*.ext", or
          "name:text" for a file that contains the text. Used only when neither
          /profile nor --profile chose profiles.
        '';
      };
      skills = lib.mkOption {
        type = lib.types.attrsOf lib.types.path;
        default = {};
        description = "Skill directories (each containing SKILL.md), by skill name.";
      };
      mcpServers = lib.mkOption {
        type = lib.types.attrsOf lib.types.anything;
        default = {};
        description = ''
          MCP servers in pi's mcp.json format. "{cwd}" in args, env and cwd is
          replaced with the session's working directory.
        '';
      };
      packages = lib.mkOption {
        type = lib.types.listOf lib.types.package;
        default = [];
        description = "Put on the agent's PATH while the profile is on.";
      };
      instructions = lib.mkOption {
        type = lib.types.lines;
        default = "";
        description = "Added to the system prompt while the profile is on. Keep it short.";
      };
    };
  });
in {
  options.pi-coding-agent = {
    enable =
      lib.mkEnableOption "enables pi-coding-agent";
    enableMcpIntegration = lib.mkOption {
      type = lib.types.bool;
      default = false;
      description = ''
        Give pi the MCP servers in programs.mcp.servers, written to
        ~/.pi/agent/mcp.json. That file is then read-only, so enabling or
        disabling a server from /mcp only lasts for the session.
      '';
    };
    providers = lib.mkOption {
      type = lib.types.attrsOf lib.types.anything;
      default = {};
      description = ''
        Model providers for ~/.pi/agent/models.json, by name. Set per host.
        With none, no models.json is written, and providers set up in pi
        itself (/login) still work.
      '';
    };
    profiles = lib.mkOption {
      type = lib.types.attrsOf profileType;
      default = {};
      description = ''
        Profiles a host can choose from with withProfiles: groups of skills,
        MCP servers and tools that are off unless switched on, so a session
        only spends context on what it needs. Defining one here costs nothing;
        only chosen profiles are built.
      '';
    };
    withProfiles = lib.mkOption {
      # Definitions in several files are merged: their lists are joined.
      type = lib.types.functionTo (lib.types.listOf lib.types.attrs);
      default = _: [];
      example = lib.literalExpression "ps: with ps; [rust c]";
      description = ''
        The profiles this host installs, picked from `profiles` like
        python3.withPackages. In pi, switch them on with `--profile rust,c`
        or `/profile`, or let pi detect them; see pi-profiles.ts.
      '';
    };
  };

  config = lib.mkIf cfg.enable {
    home.file = {
      "${configDir}/agent/mcp.json" = lib.mkIf (cfg.enableMcpIntegration && config.programs.mcp.enable && mcpServers != {}) {
        text = builtins.toJSON {inherit mcpServers;};
      };
      "${configDir}/agent/models.json" = lib.mkIf (cfg.providers != {}) {
        text = builtins.toJSON {inherit (cfg) providers;};
      };
      "${configDir}/agent/SYSTEM.md".text = ''
        You're running on NixOS with limited global packages available. If you need a package such as Python, run it using nix-shell, e.g. nix-shell -p python3 --command "python3 script.py". To find the package name use nix-locate like so: `nix-locate -r 'bin/<binary name you want>$'` where the -r is for regex mode and the trailing $ is to match end of line.
      '';
      "${configDir}/agent/extensions/profiles.ts".source = ./pi-profiles.ts;
      "${configDir}/agent/profiles.json".text = builtins.toJSON (lib.listToAttrs (map (p: {
        inherit (p) name;
        value = {
          inherit (p) description detect mcpServers instructions;
          path = map (pkg: "${lib.getBin pkg}/bin") p.packages;
          skillsDir =
            if p.skills == {}
            then null
            else skillsDir p.name p.skills;
        };
      }) (cfg.withProfiles cfg.profiles)));
    };
    home.packages = [unstable-pkgs.pi-coding-agent];
  };
}
