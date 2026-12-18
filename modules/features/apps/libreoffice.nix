{
  # LibreOffice: the Qt build follows the desktop's colours. Upstream dropped the fresh/still
  # split for a single release line, so there is no branch to choose.
  flake.modules.nixos.libreoffice =
    { pkgs, ... }:
    {
      environment.systemPackages = with pkgs; [
        libreoffice-qt

        # Spell checking, found in /run/current-system/sw/share/hunspell.
        hunspellDicts.en_US
        hunspellDicts.it_IT
      ];
    };
}
