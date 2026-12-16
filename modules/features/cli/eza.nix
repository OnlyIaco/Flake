{ config, ... }:
let
  homeManager = config.flake.modules.homeManager;
in
{
  # eza: `ls` replacement with colors and icons.
  flake.modules.nixos.eza =
    { pkgs, ... }:
    {
      home-manager.sharedModules = [ homeManager.eza ];

      # Icons only: graphical terminals use it as a fallback for any main font.
      fonts.packages = [ pkgs.nerd-fonts.symbols-only ];
    };

  flake.modules.homeManager.eza = {
    # Also aliases ls, ll, la, lt (tree) and lla to eza.
    programs.eza = {
      enable = true;
      icons = "auto"; # only when the output is a terminal
      git = true; # git status column in long listings
      extraOptions = [
        "--group" # group column in long listings
        "-a" # Show hidden folders by default
      ];
    };

    home.shellAliases = {
      l = "eza -lah";
    };
  };
}
