{
  # nh: `nh os switch` (package diff, --ask), `nh os build`, `nh search`, `nh clean`.
  # Run it from the repository (no NH_FLAKE): `nh os switch .`
  flake.modules.nixos.nh =
    { pkgs, ... }:
    {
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

      # dix: the package diff that `nh os switch --target-host` shows is computed on the target,
      # which needs dix (>= 3.0.0) installed; without it nh skips the diff (and still deploys).
      environment.systemPackages = [ pkgs.dix ];
    };
}
