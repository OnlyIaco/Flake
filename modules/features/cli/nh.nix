{
  # nh: `nh os switch` (package diff, --ask), `nh os build`, `nh search`, `nh clean`.
  # Run it from the repository (no NH_FLAKE): `nh os switch .`
  flake.modules.nixos.nh = {
    programs.nh = {
      enable = true;

      # Weekly garbage collection (replaces nix.gc): keeps everything from the last 7 days
      # and in any case the last 10 generations (as many as the boot menu shows).
      clean = {
        enable = true;
        dates = "weekly";
        extraArgs = "--keep-since 7d --keep 10";
      };
    };
  };
}
