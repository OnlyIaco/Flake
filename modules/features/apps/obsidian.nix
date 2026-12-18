{ config, ... }:
let
  homeManager = config.flake.modules.homeManager;
in
{
  # Obsidian (unfree): Markdown notes. The module also turns off its self-updater
  # (merged into obsidian.json, so the app's other settings stay editable).
  flake.modules.nixos.obsidian = {
    home-manager.sharedModules = [ homeManager.obsidian ];
  };

  flake.modules.homeManager.obsidian = {
    programs.obsidian = {
      enable = true;
      cli.enable = true;
    };
  };
}
