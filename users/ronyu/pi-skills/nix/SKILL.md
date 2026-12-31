---
name: nix
description: How to work on Nix code, flakes, NixOS and Home Manager configurations - looking up the options and package versions this flake actually uses, building and checking changes safely, debugging evaluation and build errors, and inspecting the Nix store. Use before changing or building any Nix configuration.
---

# Working with Nix, NixOS and Home Manager

## Rules

- Never activate a configuration (`nixos-rebuild switch|boot|test`, `nh os switch`,
  `home-manager switch`) unless the user asks: build and evaluate only.
- Flakes only see files git knows about. After creating a file, run
  `git add -N FILE`, or evaluation fails with "path ... does not exist".
- Don't edit `flake.lock` by hand, and don't run `nix flake update` unless asked.
- Builds can be heavy. Prefer `nix eval` to check a change; build only what you need.

## Look things up

The nixos tool (mcp__nixos__nix) searches current nixpkgs, NixOS, Home Manager
and the NixOS wiki. A flake may pin older versions, so confirm in the flake itself.
Replace HOST with a name from `nix flake show` or `nix eval .#nixosConfigurations --apply builtins.attrNames`.

| Question | Command |
|---|---|
| Value of an option on a host | `nix eval .#nixosConfigurations.HOST.config.services.foo.enable` |
| Home Manager value for a user | `nix eval .#nixosConfigurations.HOST.config.home-manager.users.USER.programs.foo.enable` |
| Option's description | `nix eval --raw .#nixosConfigurations.HOST.options.services.foo.enable.description` |
| Which files set an option, and to what | `nix eval --json .#nixosConfigurations.HOST.options.services.foo.enable.definitionsWithLocations` |
| Where an option is declared (module source) | `nix eval --json .#nixosConfigurations.HOST.options.services.foo.enable.declarations` |
| Package version this host uses | `nix eval --raw .#nixosConfigurations.HOST.pkgs.foo.version` |
| Which package provides a program | `nix-locate -r 'bin/PROGRAM$'` |
| Read a module's or package's source | the path from `declarations`, or `nix eval --raw .#nixosConfigurations.HOST.pkgs.foo.meta.position` |

`nix eval nixpkgs#foo` uses the system's nixpkgs registry, which may differ from
the flake's pin: go through `.#nixosConfigurations.HOST.pkgs` instead.

## Check and build

- Evaluate a whole host without building: `nix eval --raw .#nixosConfigurations.HOST.config.system.build.toplevel.drvPath`
- Build without activating: `nix build --no-link .#nixosConfigurations.HOST.config.system.build.toplevel`
- Build one package: `nix build --no-link --print-out-paths .#nixosConfigurations.HOST.pkgs.foo`
- What changed against the running system: `nvd diff /run/current-system RESULT`, or `nix-diff` on two `.drv` files for why something rebuilds
- Format with the project's formatter if it has one (`nix fmt`), else match the surrounding style

## Errors

- Evaluation error: rerun with `--show-trace` and read the trace bottom-up for the first file in this repo.
- "infinite recursion": usually `config` used to decide `imports`, or an option defined in terms of itself.
- "attribute ... missing": check the name with the nixos tool or `nix eval ... --apply builtins.attrNames`.
- "option ... does not exist": wrong path, a module that isn't imported, or an option added in a newer version.
- Build failure: the error tail is printed; the full log is `nix log /nix/store/....drv`.
- Fetcher hash: set `hash = lib.fakeHash;`, build, and copy the `got:` value.

## The store

- Run a program without installing it: `nix shell nixpkgs#foo -c foo ARGS` or `nix-shell -p foo --run 'foo ARGS'`
- Closure size: `nix path-info -Sh PATH`; largest dependencies: `nix path-info -rSh PATH | sort -k2 -h | tail`
- Why A depends on B: `nix why-depends A B`
- What is the running system: `/run/current-system`; generations: `nixos-rebuild list-generations`
