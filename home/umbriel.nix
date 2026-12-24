{
  pkgs,
  lib,
  config,
  ...
}:
let
  # A theme is a folder with umbriel.toml, noctalia.sh and optionally palette.json,
  # which noctalia then knows as `custom <folder name>`
  themes = ../assets/themes;
  palettes = lib.filterAttrs (name: _: builtins.pathExists (themes + "/${name}/palette.json")) (
    builtins.readDir themes
  );
in
{
  programs.noctalia = {
    enable = true;
    # adds shell.gloss, used by the aero theme
    package = pkgs.noctalia.overrideAttrs (old: {
      patches = (old.patches or [ ]) ++ [ ../patches/noctalia/gloss.patch ];
    });
    settings = ../assets/noctalia-config.toml;
  };

  # input for the kitty user template in noctalia-config.toml
  xdg.configFile = {
    "noctalia/templates/kitty.conf".source =
      "${config.programs.noctalia.package}/share/noctalia/assets/templates/kitty/kitty.conf";
    "noctalia/templates/terminal-sequences".source = ../assets/noctalia-terminal-sequences;
    "noctalia/templates/zellij.kdl".source = ../assets/noctalia-zellij.kdl;
    "desktop-themes".source = themes;
  }
  // lib.mapAttrs' (
    name: _:
    lib.nameValuePair "noctalia/palettes/${name}.json" { source = themes + "/${name}/palette.json"; }
  ) palettes;

  home.packages = [
    pkgs.adw-gtk3 # noctalia selects its light or dark variant for GTK3 apps
    (pkgs.writeShellApplication {
      name = "desktop-theme";
      text = builtins.readFile ../assets/desktop-theme.sh;
    })
  ];

  gtk = {
    enable = true;
    # no colorScheme: noctalia syncs it with the active theme, and activation would reset it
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
    "umbriel-config" = {
      source = ../assets/umbriel.toml;
      target = ".config/umbriel/config.toml";
    };
  };

  services.udiskie = {
    enable = true;
    settings.program_options.file_manager = "${pkgs.nautilus}/bin/nautilus";
  };
}
