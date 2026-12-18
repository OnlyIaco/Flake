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
        # Python (nixpkgs' default version)
        python3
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
