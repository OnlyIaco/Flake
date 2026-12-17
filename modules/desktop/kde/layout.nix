{
  # How Plasma is laid out: window buttons, KRunner, panel.
  flake.modules.homeManager.kde = {
    programs.plasma = {
      kwin.titlebarButtons = {
        left = [ ];
        right = [
          "minimize"
          "maximize"
          "close"
        ];
      };

      # KRunner floating in the centre, opened by tapping Meta (Alfred style);
      # the menu button stays on the panel (Alt+F1).
      krunner.position = "center";
      configFile.kwinrc.ModifierOnlyShortcuts.Meta = "org.kde.krunner,/App,,toggleDisplay";

      panels = [
        {
          location = "bottom";
          floating = false;
          hiding = "none";
          widgets = [
            "org.kde.plasma.kickoff"
            {
              iconTasks.launchers = [
                "applications:systemsettings.desktop"
                "preferred://filemanager"
                "applications:firefox.desktop"
                "applications:com.mitchellh.ghostty.desktop"
              ];
            }
            "org.kde.plasma.marginsseparator"
            {
              systemTray.items.hidden = [ "org.kde.plasma.clipboard" ];
            }
            "org.kde.plasma.digitalclock"
            "org.kde.plasma.showdesktop"
          ];
        }
      ];
    };
  };
}
