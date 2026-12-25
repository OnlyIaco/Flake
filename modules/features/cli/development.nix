{
  # Compilers and interpreters, installed globally for quick work
  # (projects can still have their own `nix develop` environment).
  flake.modules.nixos.development =
    { pkgs, ... }:
    {
      environment.systemPackages = with pkgs; [
        # C/C++
        gcc
        gnumake
        # Python (nixpkgs' default version). Without its `doc` attribute: NixOS installs every
        # package's `doc` (documentation.doc), and for Python that's a separate package building
        # the HTML manual with Sphinx: downloaded when cached, a long build (or a failing one, as
        # with 3.14.11) when not. The manual is online: https://docs.python.org
        (builtins.removeAttrs python3 [ "doc" ])
        # Rust
        rustc
        cargo
      ];

      # Java: also sets JAVA_HOME.
      programs.java = {
        enable = true;
        package = pkgs.jdk21_headless;
      };
    };
}
