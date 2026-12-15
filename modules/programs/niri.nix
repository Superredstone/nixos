{ pkgs, lib, ... }:
{
  programs.niri.enable = true;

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
    # For god's sake, never touch this code again, so much pain has been released on the following lines.
    portal = {
      enable = true;
      xdgOpenUsePortal = true;
      extraPortals = lib.mkForce [
        pkgs.xdg-desktop-portal-gnome
        pkgs.xdg-desktop-portal-gtk
      ];
      config = {
        niri = {
          default = lib.mkForce [
            "gnome"
            "gtk"
          ];
          "org.freedesktop.impl.portal.ScreenCast" = [ "gnome" ];
          "org.freedesktop.impl.portal.Screenshot" = [ "gnome" ];
        };
      };
    };
  };
}
