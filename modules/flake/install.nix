{
  # Interactive installer: `nix run .#install` (logic in install.sh).
  perSystem =
    { lib, pkgs, ... }:
    {
      apps.install = {
        type = "app";
        program = lib.getExe (
          pkgs.writeShellApplication {
            name = "install";
            # `nix` comes from the system running the script, with its own configuration.
            runtimeInputs = with pkgs; [
              coreutils
              git
              gnugrep
              gnused
              gum
              nixos-anywhere
              openssh
            ];
            text = builtins.readFile ./install.sh;
          }
        );
        meta.description = "Install a host of this flake on a machine over SSH";
      };
    };
}
