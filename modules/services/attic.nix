{
  config,
  lib,
  ...
}: {
  # Default set in private/settings.nix.
  options.attic.substituter = lib.mkOption {
    type = lib.types.str;
    description = "URL of the self-hosted attic binary cache (hexnas-public).";
  };

  config.nix.settings = {
    substituters = [config.attic.substituter];
    trusted-substituters = [config.attic.substituter];
    trusted-public-keys = [
      "hexnas-public:Y9nugiPB+LsvTJr8fILWlvTfK54op6YuGNk7RUOMhFc="
    ];
  };
}
