{
  description = "Nix flake for pi-coding-agent and related pi extensions";

  inputs = {
    nixpkgs.url = "github:nixos/nixpkgs/nixpkgs-unstable";

    pi-upstream = {
      url = "github:earendil-works/pi/v1.7.0";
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
    videoOverlay = import ./overlays/badwater-video {};
    reaOverlay = import ./overlays/rea {};
    seniorSwarmOverlay = import ./overlays/badwater-senior-swarm {};
    gitlabOverlay = import ./overlays/badwater-gitlab {};
    screenshotOverlay = import ./overlays/badwater-screenshot {};
    uxUiSkillsOverlay = import ./overlays/ux-ui-agent-skills {};
    visualSkillsOverlay = import ./overlays/visual-skills {inherit taste-skill cook emilkowalski-skills;};

    defaultOverlay = final: prev:
      (piVimOverlay final prev)
      // (piSearchOverlay final prev)
      // (piPackagesOverlay final prev)
      // (piCodingAgentOverlay final prev)
      // (videoOverlay final prev)
      // (reaOverlay final prev)
      // (seniorSwarmOverlay final prev)
      // (gitlabOverlay final prev)
      // (screenshotOverlay final prev)
      // (uxUiSkillsOverlay final prev)
      // (visualSkillsOverlay final prev);
  in {
    overlays = {
      default = defaultOverlay;
      pi-vim = piVimOverlay;
      pi-search = piSearchOverlay;
      pi-packages = piPackagesOverlay;
      pi-coding-agent = piCodingAgentOverlay;
      badwater-video = videoOverlay;
      rea = reaOverlay;
      badwater-senior-swarm = seniorSwarmOverlay;
      badwater-gitlab = gitlabOverlay;
      badwater-screenshot = screenshotOverlay;
      ux-ui-agent-skills = uxUiSkillsOverlay;
      visual-skills = visualSkillsOverlay;
    };

    packages = forAllSystems (system: let
      pkgs = import nixpkgs {
        inherit system;
        overlays = [self.overlays.default];
        config.allowUnfree = true;
      };
    in
      {
        inherit (pkgs) pi-vim pi-search pi-search-mcp rpiv-todo pi-archimedes pi-subagents remote-pi plannotator-pi-extension ponytail pi-wait-what pi-lsp pi-chrome-devtools pi-btw pi-goal pi-coding-agent;
        inherit (pkgs) pi-taste-skill pi-cook pi-apple-design;
        badwater-senior-swarm = pkgs.badwater-senior-swarm;
        badwater-gitlab = pkgs.badwater-gitlab;
        hunk-review = pkgs.piPackages.hunk-review.package;
        default = pkgs.pi-coding-agent;
      }
      // nixpkgs.lib.optionalAttrs pkgs.stdenv.hostPlatform.isLinux {
        inherit (pkgs) badwater-video badwater-craft-mcp badwater-senior-swarm-browser badwater-screenshot ux-ui-agent-skills;
      }
      // nixpkgs.lib.optionalAttrs (system == "x86_64-linux") {
        inherit (pkgs) rea;
      });

    # This package runs the footer checks during its build, not only via flake check.
    checks = forAllSystems (system: let
      pkgs = nixpkgs.legacyPackages.${system};
      core = self.packages.${system}.pi-coding-agent;
    in
      {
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
        badwater-senior-swarm-native =
          pkgs.runCommand "badwater-senior-swarm-native-tests" {
            nativeBuildInputs = [core.nodejs pkgs.git pkgs.bash pkgs.coreutils];
          } ''
            export HOME="$TMPDIR/home" XDG_STATE_HOME="$TMPDIR/state" PI_OFFLINE=1 GIT_CONFIG_NOSYSTEM=1 BADWATER_SENIOR_SWARM_NATIVE_FIXTURE=1
            mkdir -p "$HOME" "$TMPDIR/work"
            cd "$TMPDIR/work"
            timeout --kill-after=5s 120s node ${./pkgs/badwater-senior-swarm/tests/native.mjs} ${self.packages.${system}.badwater-senior-swarm}
            touch "$out"
          '';
        badwater-senior-swarm =
          pkgs.runCommand "badwater-senior-swarm-runtime-tests" {
            nativeBuildInputs = [core.nodejs pkgs.git pkgs.bash pkgs.coreutils];
          } ''
            export HOME="$TMPDIR/home" TMPDIR="$TMPDIR" PI_OFFLINE=1 GIT_CONFIG_NOSYSTEM=1
            mkdir -p "$HOME" "$TMPDIR/work"
            cp -r ${self.packages.${system}.badwater-senior-swarm} "$TMPDIR/work/badwater-senior-swarm"
            chmod -R u+w "$TMPDIR/work/badwater-senior-swarm"
            cd "$TMPDIR/work/badwater-senior-swarm"
            mapfile -t tests < <(find tests -maxdepth 1 -name '*.test.mjs' ! -name 'browser*.test.mjs' | sort)
            test "''${#tests[@]}" -gt 0
            timeout --kill-after=5s 120s node --test "''${tests[@]}"
            touch "$out"
          '';
      }
      // nixpkgs.lib.optionalAttrs (system != "aarch64-darwin") {
        badwater-video = self.packages.${system}.badwater-video;
        ux-ui-agent-skills = self.packages.${system}.ux-ui-agent-skills;
        badwater-senior-swarm-browser = self.packages.${system}.badwater-senior-swarm-browser;
        badwater-screenshot =
          pkgs.runCommand "badwater-screenshot-tests" {
            nativeBuildInputs = [self.packages.${system}.badwater-screenshot.pythonPackage core.nodejs pkgs.coreutils];
          } ''
            export HOME="$TMPDIR/home" XDG_STATE_HOME="$TMPDIR/state" XDG_CONFIG_HOME="$TMPDIR/config" PYTHONDONTWRITEBYTECODE=1 PI_OFFLINE=1 BADWATER_SCREENSHOT_FIXTURE=1
            mkdir -p "$HOME" "$XDG_CONFIG_HOME" "$TMPDIR/work"
            cd "$TMPDIR/work"
            python ${self.packages.${system}.badwater-screenshot}/tests/test_backend.py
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
