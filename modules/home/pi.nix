{
  pkgs,
  unstable-pkgs,
  lib,
  config,
  ...
}: {
  options.pi-coding-agent = {
    enable =
      lib.mkEnableOption "enables pi-coding-agent";
  };

  config = let
    configDir = ".pi";
  in
    lib.mkIf config.pi-coding-agent.enable {
      home.file = {
        "${configDir}/agent/models.json" = {
          enable = config.pi-coding-agent.enable;
          text = builtins.toJSON {
            providers.ollama = {
              baseUrl = "http://localhost:11434/v1";
              api = "openai-completions";
              apiKey = "ollama";
              models = [
                {
                  id = "qwen3.8:27b-64k";
                  contextWindow = 65536;
                }
              ];
            };
          };
        };
        "${configDir}/agent/SYSTEM.md" = {
          enable = config.pi-coding-agent.enable;
          text = ''
            You're running on NixOS with limited global packages available. If you need a package such as Python, run it using nix-shell, e.g. nix-shell -p python3 --command "python3 script.py". To find the package name use nix-locate like so: `nix-locate -r 'bin/<binary name you want>$'` where the -r is for regex mode and the trailing $ is to match end of line.
          '';
        };
      };
      home.packages = with pkgs;
        [
        ]
        ++ (with unstable-pkgs; [
          pi-coding-agent
        ]);
    };
}
