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

## nixpkgs and nixpkgs-unstable

The hosts use two nixpkgs: `nixpkgs` (the NixOS release, `pkgs`) and
`nixpkgs-unstable` (newer packages, `unstable-pkgs` in modules). Versions differ, e.g.
pi-coding-agent is 1.6.0 in one and 1.10.0 in the other.

- `nix-shell -p foo`, `nix shell nixpkgs#foo` and `nix eval nixpkgs#foo` use the
  running system's `nixpkgs`: the registry and `NIX_PATH` point at the exact source it was built from.
- Nothing points at unstable, so pin it to the revision this computer uses. Get the revision
  by input name (never from flake.lock node names like `nixpkgs_3`; they change):
  `nix eval --raw .#nixosConfigurations.HOST._module.specialArgs.inputs.nixpkgs-unstable.rev`
  This is what the checkout would build. It's what is running if
  `nix eval --raw .#nixosConfigurations.HOST.config.system.nixos.revision` equals
  `nixpkgsRevision` in `nixos-version --json`; if not, the lock changed since the last switch: tell the user.
- Then: `nix-shell -I nixpkgs=flake:github:NixOS/nixpkgs/REV -p foo` or `nix shell github:NixOS/nixpkgs/REV#foo`
- Evaluating in the config: `P=.#nixosConfigurations.HOST.pkgs` for nixpkgs,
  `.#nixosConfigurations.HOST._module.specialArgs.unstable-pkgs` for unstable. These
  include the config's overlays and allowUnfree; the registry `nixpkgs` doesn't, so an
  unfree package needs `NIXPKGS_ALLOW_UNFREE=1` (plus `--impure` with `nix shell`).

## From a program on PATH to its package, Nix code, source and docs

Below, `P` is `.#nixosConfigurations.HOST.pkgs` inside the config repo, or `nixpkgs`
elsewhere (on flake-based NixOS the `nixpkgs` registry entry is the system's pin).

1. Store path: `readlink -f "$(command -v foo)"`; the package is the first four path
   parts, `/nix/store/HASH-NAME`.
   - If `file` says it's a script, it's a wrapper: its last `exec` line names the real
     program; repeat on that.
   - Setuid programs in `/run/wrappers/bin`: `nix eval --raw .#nixosConfigurations.HOST.config.security.wrappers.foo.source`
2. Attribute name: `nix-locate --minimal -w --at-root /bin/foo` (e.g. `kitty.out` → `kitty`),
   or guess it from NAME. Confirm `nix eval --raw P.ATTR.outPath` prints the same store
   path. If it differs, try the unstable `P` (see above), or look for an overlay:
   `rg -n ATTR` in the config.
3. Nix code: `nix eval --raw P.ATTR.meta.position` gives `FILE:LINE` of its nixpkgs
   expression, readable in the store. The nixpkgs patches: `nix eval --json P.ATTR.patches`.
4. Derivation (the build recipe): `nix-store -q --deriver STOREPATH` names the `.drv`.
   It's often missing when the package came from the binary cache; then use
   `nix derivation show P.ATTR`, which works either way. Summary:
   `nix derivation show P.ATTR | jq 'first(.. | objects | select(has("src") and has("pname"))) | {pname, version, src}'`
5. Source:
   - Upstream: `nix eval --json P.ATTR.src.urls` (or `.src.url`, `.src.rev`), `nix eval --raw P.ATTR.meta.homepage`
   - The exact source nixpkgs built, fetched from the cache or upstream:
     `nix build --no-link --print-out-paths P.ATTR.src`. It's a directory or a tarball;
     extract a tarball into a scratch directory with `tar xf`.
   - With nixpkgs' patches applied, in an empty scratch directory:
     `nix print-dev-env P.ATTR > env.sh && bash -c 'source env.sh; unpackPhase; cd "$sourceRoot"; patchPhase; pwd'`
6. Documentation:
   - `foo --help`; `man foo` (plain text when piped); `man -w foo` shows the file.
   - `ls STOREPATH/share/doc STOREPATH/share/info`; read info pages with `info -o - foo`.
   - Manuals are often in separate outputs that aren't installed: `nix eval --json P.ATTR.outputs`,
     then `nix build --no-link --print-out-paths P.ATTR.man` (or `.doc`, `.devdoc`) and
     `man -l OUT/share/man/man1/foo.1.gz` or `ls OUT/share/doc`.
   - Which package has a man page: `nix-locate -w /share/man/man1/foo.1.gz`
   - Online: `meta.homepage`, `meta.changelog`.

## Dependencies, both ways

What it uses:
- At run time, direct: `nix-store -q --references STOREPATH`; everything:
  `nix-store -q --requisites STOREPATH`; as a tree: `nix-store -q --tree STOREPATH | head -50`
- At build time, as declared: `nix eval P.ATTR.buildInputs --apply 'map (p: p.name or p)'`
  (also `nativeBuildInputs`, `propagatedBuildInputs`); as derivations: `nix-store -q --references DRV`
- Why A needs B: `nix why-depends A B` (run time) or `nix why-depends --derivation P.A P.B`
  (build time; evaluates only, builds nothing)

What uses it:
- In the running system, and through what: `nix why-depends /run/current-system STOREPATH`
  (for a flake host that isn't built yet this builds it: avoid)
- Every store path that refers to it, garbage included: `nix-store -q --referrers STOREPATH`;
  only live ones: `comm -12 <(nix-store -q --referrers STOREPATH | sort) <(nix-store -q --requisites /run/current-system | sort)`
- Packages in nixpkgs that use it as an input: `rg -l -w ATTR "$(nix eval --raw P.path)/pkgs"`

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
