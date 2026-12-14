{ config, ... }:
let
  homeManager = config.flake.modules.homeManager;
in
{
  # zsh for every user of the machine (root stays on bash), configured with Home Manager.
  flake.modules.nixos.zsh =
    { pkgs, ... }:
    {
      programs.zsh = {
        enable = true;
        # Completions and prompt are set up by Home Manager: avoid running compinit twice.
        enableCompletion = false;
        promptInit = "";
      };

      # Completions of system-wide packages.
      environment.pathsToLink = [ "/share/zsh" ];

      users = {
        # Every user without an explicit shell.
        defaultUserShell = pkgs.zsh;
        users.root.shell = pkgs.bashInteractive;
      };

      home-manager.sharedModules = [ homeManager.zsh ];
    };

  flake.modules.homeManager.zsh = {
    programs.zsh = {
      enable = true;
      enableCompletion = true;

      history = {
        size = 10000;
        save = 10000;
        share = true; # between open terminals
        ignoreDups = true; # no consecutive duplicates
        ignoreSpace = true; # commands starting with a space are not saved
      };

      oh-my-zsh = {
        enable = true;
        theme = "darkblood";
        plugins = [
          "colored-man-pages"
          "extract" # `extract <archive>`
          "git"
          "history-substring-search" # type part of a command, then ↑/↓
          "sudo" # Esc Esc: prepend sudo to the previous command
        ];
      };

      initContent = ''
        # Empty line before every prompt except the first one (and the first after `clear`).
        _prompt_spacer() {
          [[ -n $_prompt_drawn ]] && print
          _prompt_drawn=1
        }
        precmd_functions+=(_prompt_spacer)
        clear() {
          command clear
          unset _prompt_drawn
        }
      '';
    };

    home.shellAliases = {
      cl = "clear";
    };
  };
}
