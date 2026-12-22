let
  name = "yet-another-monochrome-icon-set";

  # YAMIS by dirn (GPL-3.0): https://bitbucket.org/dirn-typo/yet-another-monochrome-icon-set
  # Pinned to an audited commit (only SVGs and text: no scripts, no external references).
  # Updating means a new rev and hash.
  yamis =
    pkgs:
    pkgs.stdenvNoCC.mkDerivation {
      pname = name;
      version = "0-unstable-2026-12-11";

      src = pkgs.fetchFromBitbucket {
        owner = "dirn-typo";
        repo = name;
        rev = "9ba011cbdf74166cadb82a76ef19b489a2fd800d";
        hash = "sha256-dGi7M5oBGcLaptyxsLs6XbDtEfDo9lRrpXx+TpRoeik=";
      };

      dontConfigure = true;
      dontBuild = true;

      installPhase = ''
        runHook preInstall
        mkdir -p $out/share/icons/${name}
        cp -r actions apps categories devices emblems mimetypes places preferences status index.theme \
          $out/share/icons/${name}/

        # Fallbacks for icons YAMIS lacks: only the installed ones (see the module below). The
        # others (Papirus-Dark, Cosmic, Adwaita) added nothing and printed a warning in every Qt app.
        substituteInPlace $out/share/icons/${name}/index.theme \
          --replace-fail "Inherits=Papirus-Dark,breeze-dark,Cosmic,Adwaita,hicolor" "Inherits=breeze-dark,hicolor"
        runHook postInstall
      '';

      meta = {
        description = "Yet Another Monochrome Icon Set";
        homepage = "https://bitbucket.org/dirn-typo/yet-another-monochrome-icon-set";
        license = pkgs.lib.licenses.gpl3Only;
      };
    };
in
{
  # `nix build .#yamis-icons` to inspect the package on its own.
  perSystem =
    { pkgs, ... }:
    {
      packages.yamis-icons = yamis pkgs;
    };

  # Monochrome icons for desktops. Plasma picks the theme in the kde module (plasma-manager);
  # Stylix passes it to the other targets that support it (e.g. Qt apps outside Plasma).
  flake.modules.nixos.icons =
    { pkgs, ... }:
    {
      environment.systemPackages = [
        (yamis pkgs)
        # Breeze Dark fills the icons YAMIS lacks; Plasma installs it too, not every desktop does.
        pkgs.kdePackages.breeze-icons
      ];

      stylix.icons = {
        enable = true;
        package = yamis pkgs;
        dark = name;
        light = name;
      };
    };
}
