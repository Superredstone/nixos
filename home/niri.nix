{ pkgs, config, ... }:
{
  programs.noctalia = {
    enable = true;
    settings = ../assets/noctalia-config.toml;
  };

  # input for the kitty user template in noctalia-config.toml
  xdg.configFile."noctalia/templates/kitty.conf".source =
    "${config.programs.noctalia.package}/share/noctalia/assets/templates/kitty/kitty.conf";
  xdg.configFile."noctalia/templates/terminal-sequences".source = ../assets/noctalia-terminal-sequences;
  xdg.configFile."noctalia/templates/zellij.kdl".source = ../assets/noctalia-zellij.kdl;

  gtk = {
    enable = true;
    colorScheme = "dark";
    gtk4.theme = null;
    iconTheme = {
      name = "Adwaita";
      package = pkgs.adwaita-icon-theme;
    };
    cursorTheme = {
      name = "Bibata-Modern-Classic";
      package = pkgs.bibata-cursors;
    };
  };

  home.file = {
    # Fix for steam cursor
    ".local/share/icons/default" = {
      source = "${pkgs.bibata-cursors}/share/icons/Bibata-Modern-Classic/";
      recursive = true;
    };
    "niri-config" = {
      source = ../assets/niri.kdl;
      target = ".config/niri/config.kdl";
    };
  };

  services.udiskie = {
    enable = true;
    settings.program_options.file_manager = "${pkgs.nautilus}/bin/nautilus";
  };
}
