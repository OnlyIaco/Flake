{
  flake.modules.nixos.nix = {
    nix = {
      # Flakes only: no nix-channel. NIX_PATH and the `nixpkgs` registry entry
      # still point at this flake's nixpkgs (set by NixOS for flake builds).
      channel.enable = false;

      settings = {
        experimental-features = [
          "nix-command"
          "flakes"
        ];
        # Deduplicate identical files in the store with hard links on every build.
        auto-optimise-store = true;
      };

      gc = {
        automatic = true;
        dates = "weekly";
        options = "--delete-older-than 7d";
      };
    };

    nixpkgs.config.allowUnfree = true;
  };
}
