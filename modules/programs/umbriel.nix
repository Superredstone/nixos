{ pkgs, currentSystemUser, ... }:
{
  programs.umbriel.enable = true;

  # let noctalia sync its appearance to the greeter without a password prompt
  security.polkit.extraConfig = ''
    polkit.addRule(function(action, subject) {
      if (action.id == "org.noctalia.greeter.sync-appearance" &&
          subject.user == "${currentSystemUser}") {
        return polkit.Result.YES;
      }
    });
  '';

  services = {
    dbus.packages = [ pkgs.nautilus ];
    dbus.implementation = "broker";
    xserver.desktopManager.runXdgAutostartIfNone = true;
    upower.enable = true;
    power-profiles-daemon.enable = true;
    udisks2.enable = true;
    gvfs.enable = true;
    gnome.gnome-keyring.enable = true;
    displayManager.noctalia-greeter = {
      enable = true;
    };
  };

  xdg = {
    mime = {
      enable = true;
      defaultApplications = {
        "application/pdf" = "firefox.desktop";
        # subtypes (code, configs, markdown) fall back to text/plain
        "text/plain" = "nvim-kitty.desktop";
        "audio/*" = [
          "mpv.desktop"
        ];
        "video/*" = [
          "mpv.desktop"
        ];
        "image/*" = [
          "org.gnome.Loupe.desktop"
        ];
      };
    };
    # programs.umbriel adds xdg-desktop-portal-umbriel (ScreenCast, Screenshot, GlobalShortcuts, InputCapture); gtk covers the rest
    portal = {
      enable = true;
      xdgOpenUsePortal = true;
      extraPortals = [ pkgs.xdg-desktop-portal-gtk ];
      config.umbriel.default = [
        "umbriel"
        "gtk"
      ];
    };
  };
}
