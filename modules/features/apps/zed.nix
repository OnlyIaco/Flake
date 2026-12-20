{ config, ... }:
let
  homeManager = config.flake.modules.homeManager;
in
{
  # Zed: code editor of graphical machines. Stylix sets the theme (Base16 Graphite) and fonts.
  flake.modules.nixos.zed = {
    home-manager.sharedModules = [ homeManager.zed ];
  };

  flake.modules.homeManager.zed =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    {
      programs.zed-editor = {
        enable = true;

        # Language servers come from Nix; Zed's own downloads don't run on NixOS
        extraPackages = with pkgs; [
          # Nix
          nixd
          nixfmt
          # Python
          basedpyright
          ruff
          # C/C++
          clang-tools
          # Java
          jdt-language-server
          # Ruby
          solargraph
          # Bash (shellcheck: diagnostics, shfmt: formatting)
          bash-language-server
          shellcheck
          shfmt
          # JavaScript/TypeScript
          vtsls
          # HTML, CSS, JSON
          vscode-langservers-extracted
          emmet-language-server
          # YAML, TOML, XML
          yaml-language-server
          taplo
          lemminx
          # Rust
          rust-analyzer
        ];

        # Installed by Zed on startup
        extensions = [
          "nix"
          "java"
          "make"
          "ruby"
          "html"
          "emmet"
          "git-firefly"
          "toml"
          "log"
          "xml"
        ];

        # Settings are merged into a writable settings.json; Nix values win on rebuild
        mutableUserSettings = true;

        userSettings = {
          # Collaboration Settings
          calls = {
            mute_on_join = true;
          };

          # Telemetry Settings
          telemetry = {
            diagnostics = false;
            metrics = false;
            anthropic_retention = false;
          };

          # Updates are managed by Nix
          auto_update = false;

          # AI Settings
          disable_ai = true;

          # Appearance Settings (theme and fonts: Stylix)
          # Zed's ui_font_size is a base size, not the labels' size: they are drawn at 0.875 of it.
          # Stylix sets it to the application size (11 pt = 14.67 px), so labels came out at ~9.6 pt;
          # dividing by 0.875 brings them to the application size, like the rest of the desktop.
          ui_font_size = lib.mkForce (config.stylix.fonts.sizes.applications * 4.0 / 3.0 / 0.875);
          base_keymap = "VSCode";
          title_bar.show_sign_in = false;

          # Editor Settings
          autosave.after_delay.milliseconds = 1000;
          soft_wrap = "editor_width";
          inlay_hints.enabled = true;
          project_panel.dock = "left";

          # Terminal Settings
          terminal = {
            dock = "bottom";
            shell.program = "zsh";
          };

          # Node.js from Nix for the servers Zed installs through npm (Zed's own Node doesn't run on NixOS)
          node = {
            path = lib.getExe pkgs.nodejs;
            npm_path = lib.getExe' pkgs.nodejs "npm";
          };

          # Language Settings
          languages = {
            Nix.language_servers = [
              "nixd"
              "!nil"
            ];
            Python.language_servers = [
              "basedpyright"
              "ruff"
              "!pyright"
              "!pylsp"
            ];
            # package-version-server only adds npm version hovers in package.json, and Zed's
            # download of it doesn't run on NixOS: json-language-server alone covers JSON.
            JSON.language_servers = [
              "json-language-server"
              "!package-version-server"
            ];
            # Only solargraph (from Nix): the others would be installed with gem
            Ruby.language_servers = [
              "solargraph"
              "!ruby-lsp"
              "!rubocop"
            ];
          };

          lsp = {
            nixd.settings.formatting.command = [ "nixfmt" ];

            # The Emmet extension never looks in PATH, it always installs via npm
            emmet-language-server.binary = {
              path = "${pkgs.emmet-language-server}/bin/emmet-language-server";
              arguments = [ "--stdio" ];
            };

            # Java Plugin
            jdtls = {
              binary.path = "${pkgs.jdt-language-server}/bin/jdtls";
              settings.java_home = "${pkgs.jdk25_headless}";
              initialization_options.settings.java.configuration.runtimes = [
                {
                  name = "JavaSE-21";
                  path = "${pkgs.jdk21_headless}/lib/openjdk";
                  default = true;
                }
              ];
            };
          };
        };
      };

      home.shellAliases = {
        zed = "zeditor"; # nixpkgs' binary name (`zed` is a ZFS tool)
      };
    };
}
