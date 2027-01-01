# Profiles for the pi coding agent: groups of skills, MCP servers and tools
# that are off until a project needs them. See modules/home/pi-profiles.ts.
{
  lib,
  pkgs,
  unstable-pkgs,
  ...
}: let
  rust-skills = pkgs.fetchgit {
    url = "https://github.com/leonardomso/rust-skills.git";
    hash = "sha256-B6E8JP78/wDdJYHp1l5cpEgxRuCzAhOhUtst4pueMw0=";
    rev = "fd2a861ab0406a4ac536a55274d14ea6fd1ca9c9";
  };

  # An MCP server that answers from a language server: definition, references,
  # hover, diagnostics, rename. Its edit_file tool is hidden; pi has its own.
  lspMcp = lsp: description: {
    command = "${pkgs.mcp-language-server}/bin/mcp-language-server";
    args = ["--workspace" "{root}" "--lsp" lsp];
    inherit description;
    exposure = "direct";
    toolExposure.edit_file = "hidden";
    timeout = 120;
  };

  # Slint's own agent skill: workflow, common mistakes, interop.
  slint-ai-plugins = pkgs.fetchgit {
    url = "https://github.com/slint-ui/ai-plugins.git";
    rev = "c2991ef3275c01ff92e74e44fecd623ec6aca621";
    hash = "sha256-YzYU024LXl2w3FAGObV8qMtL+gqmbE0UYNov6J36l8Y=";
  };

  # The Slint guide and language reference as Markdown, downloaded once so the
  # agent can search it offline. The version matches pkgs.slint-viewer.
  slintVersion = "1.19.0";
  slint-docs =
    pkgs.runCommand "slint-docs-${slintVersion}" {
      nativeBuildInputs = [pkgs.curl];
      SSL_CERT_FILE = "${pkgs.cacert}/etc/ssl/certs/ca-bundle.crt";
      outputHashMode = "recursive";
      outputHashAlgo = "sha256";
      outputHash = "sha256-oaU+1y0wfUeVYrzdMKmMrthTOv+IOIn3//QKz8lSeZM=";
    } ''
      base=https://releases.slint.dev/${slintVersion}/docs/slint
      mkdir -p $out/docs
      curl -sSfL --retry 3 "$base/llms.txt" -o llms.txt
      for url in $(grep -oE "\($base/[^)]+\.md\)" llms.txt | tr -d '()'); do
        rel=''${url#$base/}
        mkdir -p "$out/docs/$(dirname "$rel")"
        curl -sSfL --retry 3 "$url" -o "$out/docs/$rel"
      done
      sed "s|$base/|docs/|g" llms.txt > $out/index.md
    '';
  slint-reference = pkgs.runCommand "slint-reference-skill" {} ''
    cp -r ${slint-docs} $out
    chmod u+w $out
    cat > $out/SKILL.md <<'EOF'
    ---
    name: slint-reference
    description: The Slint ${slintVersion} documentation, offline - every element, property, std-widget, layout, property type and global function, plus the language guide. Use to look up exact names and signatures for .slint code instead of guessing or fetching docs.slint.dev.
    ---

    # Slint ${slintVersion} reference

    The pages are Markdown (raw MDX: skip `import` lines) under `docs/` next to this file.
    `index.md` lists every page with a one-line description: grep it rather than reading it whole.

    Find an element's or widget's page by its name: `rg -i '\[TouchArea\]' index.md`. Then read only that page.

    Where things are:
    - Built-in elements, by area: `docs/reference/elements/` (Text, Rectangle, Image, Path),
      `gestures/` (TouchArea, Flickable, ...), `keyboard-input/` (FocusScope, TextInput, ...),
      `window/` (Window, PopupWindow, Dialog, ...), `drag-and-drop/`; all under `docs/reference/`
    - Std-widgets (Button, LineEdit, ListView, ...): `docs/reference/std-widgets/<group>/<name>.md`
    - Layouts: `docs/reference/layouts/`, property types: `docs/reference/property-types/`
    - Language syntax: `docs/reference/language/`, global functions: `docs/reference/global-functions/`
    - Guide (concepts, coding patterns, tooling): `docs/guide/`

    The project may use an older Slint; features newer than its version won't compile there.
    EOF
    sed -i 's/^    //' $out/SKILL.md
  '';

  # agent-browser drives a visible Brave window (Brave is already installed on
  # every desktop host) with its own persistent profile, so cookies and logins
  # survive and the user can solve CAPTCHAs in the same window. One named
  # session keeps it apart from other agent-browser users.
  agent-browser = pkgs.symlinkJoin {
    name = "agent-browser-brave";
    paths = [pkgs.agent-browser];
    nativeBuildInputs = [pkgs.makeWrapper];
    postBuild = ''
      wrapProgram $out/bin/agent-browser \
        --set-default AGENT_BROWSER_EXECUTABLE_PATH ${lib.getExe unstable-pkgs.brave} \
        --set-default AGENT_BROWSER_HEADED 1 \
        --set-default AGENT_BROWSER_SESSION pi \
        --run 'export AGENT_BROWSER_PROFILE="''${AGENT_BROWSER_PROFILE:-''${XDG_DATA_HOME:-$HOME/.local/share}/agent-browser/pi-profile}"'
    '';
  };
in {
  # Every host gets these; a host adds more with its own withProfiles.
  pi-coding-agent.withProfiles = ps: with ps; [rust c slint linux nix browser];

  pi-coding-agent.profiles = {
    rust = {
      description = "rust-skills, rust-analyzer";
      detect = ["Cargo.toml"];
      skills = {inherit rust-skills;};
      mcpServers.rust-lsp = lspMcp "${pkgs.rust-analyzer}/bin/rust-analyzer" "rust-analyzer for this project";
      instructions = ''
        This is a Rust project. Check changes with `cargo check` or `cargo clippy`, and run `cargo test`.
        Prefer the mcp__rust_lsp__* tools (definition, references, hover, diagnostics) to reading whole files.
      '';
    };
    c = {
      description = "clangd";
      detect = ["CMakeLists.txt" "meson.build" "compile_commands.json" "configure.ac" "*.c"];
      mcpServers.c-lsp = lspMcp "${pkgs.clang-tools}/bin/clangd" "clangd for this project";
      instructions = ''
        This is a C project. Build with its own build system (CMake, Meson, Make or autotools).
        Prefer the mcp__c_lsp__* tools (definition, references, hover, diagnostics) to reading whole files; clangd needs compile_commands.json for accurate answers.
      '';
    };
    slint = {
      description = "Slint skill, offline Slint ${slintVersion} docs, slint-viewer";
      detect = [
        "*.slint"
        "slint-project.json"
        "Cargo.toml:slint"
        "CMakeLists.txt:Slint"
        "package.json:slint-ui"
        "pyproject.toml:slint"
      ];
      skills = {
        slint = "${slint-ai-plugins}/skills/slint";
        inherit slint-reference;
      };
      packages = [pkgs.slint-viewer];
      instructions = ''
        This project's UI is written in Slint. Slint's syntax has changed between versions, so don't write .slint code from memory: look up elements, properties and widgets with the slint-reference skill, and read the slint skill before larger UI work.
        Check every .slint file you edit with `slint-viewer --check <file>`.
      '';
    };
    # No auto-detect: turn it on with `pi --profile linux` or /profile.
    linux = {
      description = "Debugging this Linux machine: logs, services, hardware";
      skills.linux-troubleshooting = ./pi-skills/linux-troubleshooting;
      # Diagnostic tools that aren't installed system-wide.
      packages = with pkgs; [
        lsof
        psmisc # fuser
        dnsutils # dig
        ethtool
        inxi
        lshw
        dmidecode
        mesa-demos # glxinfo, eglinfo
        vulkan-tools # vulkaninfo
        libva-utils # vainfo
      ];
      instructions = ''
        You're helping debug a problem on this Linux (NixOS) machine. Read the linux-troubleshooting skill for where logs, configuration and diagnostics are.
        Gather evidence before changing anything, and keep output short with tail, grep or head.
        When a command needs root, ask the user to run it. On NixOS, /etc is generated: fixes go into the Nix configuration, not into files under /etc.
      '';
    };
    nix = {
      description = "Nix, NixOS and Home Manager: mcp-nixos, nvd, nix-diff";
      detect = [
        "configuration.nix"
        "home.nix"
        "flake.nix:nixosConfigurations"
        "flake.nix:homeConfigurations"
        "flake.nix:darwinConfigurations"
      ];
      skills.nix = ./pi-skills/nix;
      mcpServers.nixos = {
        command = "${pkgs.mcp-nixos}/bin/mcp-nixos";
        description = "Search nixpkgs, NixOS and Home Manager options, the NixOS wiki and package version history";
        exposure = "direct";
      };
      packages = with pkgs; [nvd nix-diff jq];
      instructions = ''
        This is a Nix / NixOS / Home Manager project. Read the nix skill before changing or building configuration.
        Look up options and packages with the mcp__nixos__* tools rather than from memory, and confirm the versions this flake pins with nix eval.
        Never activate a configuration (switch, boot, test) unless the user asks.
      '';
    };
    browser = {
      description = "Web search and browsing in a visible Brave window (agent-browser)";
      skills.browser = ./pi-skills/browser;
      packages = [agent-browser];
      instructions = ''
        You can browse the web with the agent-browser CLI, in a Brave window the user can see. Read the browser skill before the first command.
        Search with Brave Search and prefer `agent-browser read` to screenshots.
        If a CAPTCHA, login or verification page appears, don't try to get around it: tell the user what is on screen, end your turn, and continue after they reply.
      '';
    };
    # SolidCraft pulls in 1.6 GiB, so only hosts that pick this profile get it.
    cad = {
      description = "SolidCraft 3D CAD";
      detect = ["*.sc"];
      # Without --headless it drives the open SolidCraft window when the app
      # allows agents to connect, and a headless session otherwise. File access
      # is limited to the project.
      mcpServers.solidcraft = {
        command = "${unstable-pkgs.solidcraft}/bin/solidcraft-cli";
        args = ["mcp" "--compact" "--allow-path" "{root}"];
        description = "SolidCraft parametric 3D CAD";
        exposure = "direct";
        timeout = 300;
      };
      # A short version of the server's own instructions, which pi doesn't
      # pass to the model.
      instructions = ''
        The mcp__solidcraft__* tools drive SolidCraft, a parametric 3D CAD app. Units are mm and degrees, Z is up.
        - For anything beyond one primitive, first call skill_reference {"skill":"solidcraft-modeling"} (file "SKILL.md" has the workflow), then inspect_design {"measure":false,"sketches":false}.
        - Work out the parameters and the expected volume and bounding box first. Build in a few batch calls with verbose: false, and name every feature.
        - find_commands {"query": "..."} finds command ids and their parameters; call_command runs one.
        - Prefer primitives with expression fields (solid.box, solid.cylinder, solid.hole, solid.fillet, solid.shell) to sketches. Every sketch must end at dof 0.
        - After each stage, call measure {} and compare volume and bounding box with your numbers; ok: true alone proves nothing.
        - Fix a wrong number with timeline.edit or parameters.change instead of rebuilding.
        - If a call fails with "still running:", don't send it again; call pending.
      '';
    };
  };
}
