{ config, ... }:
let
  homeManager = config.flake.modules.homeManager;

  lock-false = {
    Value = false;
    Status = "locked";
  };
  lock-empty-string = {
    Value = "";
    Status = "locked";
  };
  # A default that can still be changed from Firefox's settings.
  default = value: {
    Value = value;
    Status = "default";
  };
in
{
  # Firefox: the browser of graphical machines, and the default one.
  flake.modules.nixos.firefox = {
    home-manager.sharedModules = [ homeManager.firefox ];
  };

  flake.modules.homeManager.firefox =
    { config, lib, ... }:
    {
      programs.firefox = {
        enable = true;
        configPath = "${config.xdg.configHome}/mozilla/firefox";

        policies = {
          DisableAppUpdate = true;
          DisableFirefoxStudies = true;
          DisablePocket = true;
          DisableTelemetry = true;
          DisableFirefoxAccounts = true;

          # Hides the profile menu (also blocks about:profiles)
          BlockAboutProfiles = true;

          # ${home} (lowercase) is the variable Firefox policies expand.
          DefaultDownloadDirectory = "\${home}/Desktop";
          DisplayMenuBar = "default-on";

          # Disables DNS prefetching
          NetworkPrediction = false;

          FirefoxHome = {
            TopSites = false;
            SponsoredTopSites = false;
            Stories = false;
            SponsoredStories = false;
            Locked = true;
          };

          UserMessaging = {
            ExtensionRecommendations = false;
            FeatureRecommendations = false;
            MoreFromMozilla = false;
            SkipOnboarding = true;
          };

          Preferences = {
            "browser.newtabpage.pinned" = lock-empty-string;
            "browser.newtabpage.activity-stream.system.showSponsored" = lock-false;
            "browser.toolbars.bookmarks.visibility" = default "never";
            "browser.topsites.contile.enabled" = lock-false;
            "browser.aboutConfig.showWarning" = default false;

            # Keeps the previous (Proton) design instead of the rounded Nova one
            "browser.nova.enabled" = lock-false;
            "browser.newtabpage.activity-stream.nova.enabled" = lock-false;

            # Restore the previous session on startup
            "browser.startup.page" = default 3;
            "browser.tabs.warnOnCloseOtherTabs" = default false;

            # Disables link prefetching and speculative connections
            "network.prefetch-next" = lock-false;
            "network.http.speculative-parallel-limit" = {
              Value = 0;
              Status = "locked";
            };

            # Disables captive portal and connectivity checks
            "network.captive-portal-service.enabled" = lock-false;
            "network.connectivity-service.enabled" = lock-false;

            # Telemetry not covered by DisableTelemetry
            "browser.newtabpage.activity-stream.telemetry" = lock-false;
            "browser.newtabpage.activity-stream.feeds.telemetry" = lock-false;
            "browser.newtabpage.activity-stream.telemetry.privatePing.enabled" = lock-false;
            "browser.search.serpEventTelemetryCategorization.enabled" = lock-false;
            "browser.crashReports.unsubmittedCheck.autoSubmit2" = lock-false;
            "browser.tabs.crashReporting.sendReport" = lock-false;
            "browser.discovery.enabled" = lock-false;
          };

          ExtensionSettings = {
            "uBlock0@raymondhill.net" = {
              install_url = "https://addons.mozilla.org/firefox/downloads/latest/ublock-origin/latest.xpi";
              installation_mode = "normal_installed";
              private_browsing = true;
            };
          };
        };

        # Telemetry prefs the Preferences policy is not allowed to set
        profiles.default.settings = {
          "toolkit.telemetry.enabled" = false;
          "toolkit.telemetry.unified" = false;
          "toolkit.telemetry.server" = "data:,";
          "toolkit.telemetry.bhrPing.enabled" = false;
          "toolkit.telemetry.firstShutdownPing.enabled" = false;
          "toolkit.telemetry.newProfilePing.enabled" = false;
          "toolkit.telemetry.shutdownPingSender.enabled" = false;
          "app.normandy.enabled" = false;
          "nimbus.telemetry.targetingContextEnabled" = false;
          "identity.fxaccounts.telemetry.clientAssociationPing.enabled" = false;
          "identity.fxaccounts.telemetry.clientInfoPing.enabled" = false;
        };
      };

      # Stylix sets fonts and reader-mode colours on these profiles.
      stylix.targets.firefox.profileNames = [ "default" ];

      # Default browser
      xdg.mimeApps = {
        enable = true;
        defaultApplications = lib.genAttrs [
          "text/html"
          "application/xhtml+xml"
          "x-scheme-handler/http"
          "x-scheme-handler/https"
          "x-scheme-handler/about"
          "x-scheme-handler/unknown"
        ] (_: "firefox.desktop");
      };
    };
}
