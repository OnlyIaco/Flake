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
        theme = ""; # custom prompt below
        plugins = [
          "colored-man-pages"
          "extract" # `extract <archive>`
          "git"
          "history-substring-search" # type part of a command, then ↑/↓
          "sudo" # Esc Esc: prepend sudo to the previous command
        ];
      };

      # darkblood's layout in the Graphite greys (terminal colours, so it follows the palette):
      #   ┌[iaco@vm] [/dev/pts/1] [main ⚡] [1]    frame: 8 (base03), content: bold 15 (base07),
      #   └[~/Shared/Flake]>                       exit code (only after a failure): 7 (base05)
      initContent = ''
        ZSH_THEME_GIT_PROMPT_PREFIX="%F{8}[%B%F{15}"
        ZSH_THEME_GIT_PROMPT_SUFFIX="%b%F{8}] "
        ZSH_THEME_GIT_PROMPT_DIRTY="%b %F{8}⚡"
        ZSH_THEME_GIT_PROMPT_CLEAN=""
        PROMPT='%F{8}┌[%B%F{15}%n%b%F{8}@%B%F{15}%m%b%F{8}] [%B%F{15}/dev/%y%b%F{8}] $(git_prompt_info)%(?..%F{8}[%F{7}%?%F{8}])
        %F{8}└[%B%F{15}%~%b%F{8}]>%f '
        PS2='%F{8} |>%f '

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
