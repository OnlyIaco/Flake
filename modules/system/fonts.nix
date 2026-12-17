{
  # Fonts for graphical sessions: Noto for text in (almost) any script, JetBrains Mono for code.
  flake.modules.nixos.fonts =
    { pkgs, ... }:
    {
      fonts = {
        packages = with pkgs; [
          noto-fonts
          noto-fonts-cjk-sans # Chinese, Japanese, Korean
          noto-fonts-color-emoji
          nerd-fonts.jetbrains-mono # JetBrains Mono with Nerd Font icons
        ];

        # Default fonts (serif, sans, monospace, emoji) are set by Stylix (modules/desktop/theme.nix).
      };
    };
}
