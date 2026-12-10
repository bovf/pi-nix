{
  description = "Nix flake for pi-coding-agent and related pi extensions";

  inputs = {
    nixpkgs.url = "github:nixos/nixpkgs/nixpkgs-unstable";

    pi-upstream = {
      url = "github:earendil-works/pi/v1.8.0";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    hunk = {
      url = "github:modem-dev/hunk/v0.25.0";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    taste-skill = {
      url = "github:Leonxlnx/taste-skill/v2.5.1";
      flake = false;
    };
    # Cook has no release tags; the lock selects the reviewed commit.
    cook = {
      url = "github:Leonxlnx/cook";
      flake = false;
    };
    emilkowalski-skills = {
      url = "github:emilkowalski/skills/main";
      flake = false;
    };
  };

  outputs = {
    self,
    nixpkgs,
    hunk,
    pi-upstream,
    taste-skill,
    cook,
    emilkowalski-skills,
    ...
  }: let
    systems = [
      "x86_64-linux"
      "aarch64-linux"
      "aarch64-darwin"
    ];

    forAllSystems = f: nixpkgs.lib.genAttrs systems (system: f system);

    appsLib = import ./nix/apps {inherit nixpkgs;};
    shellsLib = import ./nix/shells;

    piVimOverlay = import ./overlays/pi-vim {};
    piSearchOverlay = import ./overlays/pi-search {};
    piPackagesOverlay = import ./overlays/pi-packages {inherit hunk;};
    piCodingAgentOverlay = import ./overlays/pi-coding-agent {inherit pi-upstream;};
    craftMcpOverlay = final: prev: prev.lib.optionalAttrs prev.stdenv.hostPlatform.isLinux {badwater-craft-mcp = final.callPackage ./overlays/badwater-craft-mcp/package.nix {};};
    reaOverlay = import ./overlays/rea {};
    gitlabOverlay = import ./overlays/badwater-gitlab {};
    screenshotOverlay = import ./overlays/badwater-screenshot {};
    uxUiSkillsOverlay = import ./overlays/ux-ui-agent-skills {};
    communityOverlay = import ./overlays/community-skills {};
    rpivOverlay = import ./overlays/rpiv {};
    visualSkillsOverlay = import ./overlays/visual-skills {inherit taste-skill cook emilkowalski-skills;};

    defaultOverlay = final: prev:
      (piVimOverlay final prev)
      // (piSearchOverlay final prev)
      // (piPackagesOverlay final prev)
      // (piCodingAgentOverlay final prev)
      // (craftMcpOverlay final prev)
      // (reaOverlay final prev)
      // (gitlabOverlay final prev)
      // (screenshotOverlay final prev)
      // (uxUiSkillsOverlay final prev)
      // (visualSkillsOverlay final prev)
      // (communityOverlay final prev)
      // (rpivOverlay final prev);
  in {
    overlays = {
      default = defaultOverlay;
      pi-vim = piVimOverlay;
      pi-search = piSearchOverlay;
      pi-packages = piPackagesOverlay;
      pi-coding-agent = piCodingAgentOverlay;
      badwater-craft-mcp = craftMcpOverlay;
      rea = reaOverlay;
      badwater-gitlab = gitlabOverlay;
      badwater-screenshot = screenshotOverlay;
      ux-ui-agent-skills = uxUiSkillsOverlay;
      visual-skills = visualSkillsOverlay;
      community-skills = communityOverlay;
      rpiv = rpivOverlay;
    };

    packages = forAllSystems (system: let
      pkgs = import nixpkgs {
        inherit system;
        overlays = [self.overlays.default];
        config.allowUnfree = true;
      };
    in
      {
        inherit (pkgs) pi-vim pi-search pi-search-mcp rpiv-todo pi-archimedes pi-subagents remote-pi pi-open-tui pi-agy-tether ponytail pi-wait-what pi-lsp pi-chrome-devtools pi-btw pi-goal pi-coding-agent;
        inherit (pkgs) pi-taste-skill pi-cook pi-apple-design pi-i-have-adhd pi-spec-kit pi-unslop-anything pi-anti-slop pi-humanlayer-skills pi-charles-skills;
        inherit (pkgs) rpiv-btw rpiv-ask-user-question rpiv-skill-changelog rpiv-skill-create-handoff;
        badwater-gitlab = pkgs.badwater-gitlab;
        hunk-review = pkgs.piPackages.hunk-review.package;
        default = pkgs.pi-coding-agent;
      }
      // nixpkgs.lib.optionalAttrs pkgs.stdenv.hostPlatform.isLinux {
        inherit (pkgs) badwater-craft-mcp badwater-screenshot ux-ui-agent-skills;
      }
      // nixpkgs.lib.optionalAttrs (system == "x86_64-linux") {
        inherit (pkgs) rea pi-raea pi-pixelcore pi-sculta;
      });

    # This package runs the footer checks during its build, not only via flake check.
    checks = forAllSystems (system: let
      pkgs = nixpkgs.legacyPackages.${system};
      core = self.packages.${system}.pi-coding-agent;
    in
      {
        pi-agy-tether = pkgs.runCommand "pi-agy-tether-passive-load" {nativeBuildInputs = [core.nodejs];} ''
          export PI_OFFLINE=1
          for mode in missing ready; do
            export HOME="$TMPDIR/$mode" XDG_CONFIG_HOME="$TMPDIR/$mode/config"
            mkdir -p "$HOME"
            (cd "$HOME" && node ${./tests/pi-agy-tether.mjs} ${core} ${self.packages.${system}.pi-agy-tether} "$mode")
          done
          touch "$out"
        '';
        rpiv-components = pkgs.runCommand "rpiv-components-tests" {nativeBuildInputs = [core.nodejs pkgs.git pkgs.coreutils];} ''
          export HOME="$TMPDIR/home" XDG_CONFIG_HOME="$TMPDIR/config" PI_OFFLINE=1 GIT_CONFIG_NOSYSTEM=1
          mkdir -p "$HOME"; cd "$HOME"
          timeout 75 node ${./tests/rpiv-components.mjs} ${core} ${with self.packages.${system}; pkgs.lib.concatStringsSep " " (map toString [rpiv-todo pi-btw rpiv-btw rpiv-ask-user-question rpiv-skill-changelog rpiv-skill-create-handoff])}
          mkdir "$TMPDIR/tui"
          (cd "$TMPDIR/tui" && HOME="$PWD" TERM=xterm-256color timeout 60 ${pkgs.python3}/bin/python3 ${./tests/pi-open-tui.py} ${core} ${self.packages.${system}.pi-open-tui} ${self.packages.${system}.rpiv-todo} ${self.packages.${system}.pi-btw})
          touch "$out"
        '';
        charles-skills = pkgs.runCommand "pi-charles-skills-discovery" {nativeBuildInputs = [core.nodejs];} ''
          export HOME="$TMPDIR/home" XDG_CONFIG_HOME="$TMPDIR/config" PI_OFFLINE=1
          mkdir -p "$HOME" "$TMPDIR/work"
          cd "$TMPDIR/work"
          node ${./tests/charles-skills.mjs} ${core} ${self.packages.${system}.pi-charles-skills} ${./pkgs/community-skills/charles-skills.json}
          touch "$out"
        '';
        community-skills = import ./tests/community-skills.nix {
          inherit pkgs core;
          packages = self.packages.${system};
        };
        visual-skills = import ./tests/visual-skills.nix {
          inherit pkgs core;
          inherit (self.packages.${system}) pi-taste-skill pi-cook pi-apple-design;
        };
        openai-context =
          pkgs.runCommand "pi-openai-context-tests" {
            nativeBuildInputs = [core.nodejs pkgs.coreutils];
          } ''
            export HOME="$TMPDIR/home" PI_OFFLINE=1
            mkdir -p "$HOME" "$TMPDIR/work"
            cd "$TMPDIR/work"
            timeout 120 node ${./tests/openai-context.mjs} ${core} ${self.packages.${system}.pi-subagents} ${./overlays/pi-coding-agent/openai-codex-context.json} ${./tests/fixtures/gpt62-catalog.json}
            touch "$out"
          '';
        archimedes-footer = self.packages.${system}.pi-archimedes;
        pi-open-tui = let
          ui = self.packages.${system}.pi-open-tui;
        in
          pkgs.runCommand "pi-open-tui-tests" {nativeBuildInputs = [core.nodejs pkgs.python3 pkgs.git pkgs.coreutils];} ''
            export PI_OFFLINE=1 GIT_CONFIG_NOSYSTEM=1 TERM=xterm-256color
            mkdir -p "$TMPDIR/rpc" "$TMPDIR/tui"
            (cd "$TMPDIR/rpc" && HOME="$PWD" timeout 75 node ${./tests/bundled-cli.mjs} ${core} ${ui})
            (cd "$TMPDIR/tui" && HOME="$PWD" timeout 60 python3 ${./tests/pi-open-tui.py} ${core} ${ui})
            touch "$out"
          '';
        badwater-gitlab =
          pkgs.runCommand "badwater-gitlab-native-tests" {
            nativeBuildInputs = [core.nodejs pkgs.coreutils];
          } ''
            export HOME="$TMPDIR/home" XDG_CONFIG_HOME="$TMPDIR/config" PI_OFFLINE=1
            mkdir -p "$HOME" "$XDG_CONFIG_HOME" "$TMPDIR/work"
            cd "$TMPDIR/work"
            timeout --kill-after=5s 90s node ${./tests/gitlab-native.mjs} ${core} ${self.packages.${system}.badwater-gitlab}
            touch "$out"
          '';
      }
      // nixpkgs.lib.optionalAttrs (system != "aarch64-darwin") {
        ux-ui-agent-skills = self.packages.${system}.ux-ui-agent-skills;
        badwater-screenshot =
          pkgs.runCommand "badwater-screenshot-tests" {
            nativeBuildInputs = [self.packages.${system}.badwater-screenshot.pythonPackage core.nodejs pkgs.coreutils];
          } ''
            export HOME="$TMPDIR/home" XDG_STATE_HOME="$TMPDIR/state" XDG_CONFIG_HOME="$TMPDIR/config" PYTHONDONTWRITEBYTECODE=1 PI_OFFLINE=1 BADWATER_SCREENSHOT_FIXTURE=1
            mkdir -p "$HOME" "$XDG_CONFIG_HOME" "$TMPDIR/work"
            cd "$TMPDIR/work"
            python ${self.packages.${system}.badwater-screenshot}/tests/test_backend.py
            BADWATER_SCREENSHOT_BROWSER_COMMAND=${self.packages.${system}.badwater-screenshot.browser}/bin/badwater-screenshot-browser \
              timeout 110 node --test ${./pkgs/badwater-screenshot-browser/tests/browser-smoke.test.mjs}
            timeout --kill-after=5s 90s node ${./tests/screenshot-native.mjs} ${core} ${self.packages.${system}.badwater-screenshot} ${self.packages.${system}.badwater-screenshot.pythonPackage}/bin/python
            touch "$out"
          '';
      }
      // nixpkgs.lib.optionalAttrs (system == "x86_64-linux") {
        rea = self.packages.${system}.rea;
      });

    apps = forAllSystems (system: appsLib.mkApps system);

    devShells = forAllSystems (system: let
      pkgs = nixpkgs.legacyPackages.${system};
      apps = appsLib.mkApps system;
    in
      shellsLib {
        inherit pkgs;
        fmtApp = apps.fmt;
      });
  };
}
