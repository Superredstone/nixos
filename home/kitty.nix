{ pkgs, ... }:
{
  programs.kitty = {
    enable = true;
    themeFile = "Catppuccin-Mocha";
    # written by noctalia's kitty template; overrides Catppuccin, which stays as the fallback when the file is missing.
    extraConfig = "include themes/noctalia.conf";
    enableGitIntegration = true;
    settings = {
      enable_audio_bell = false;
      hide_window_decorations = true;
      # linux_display_server = "x11"; # This is how you get borders in gnome!
    };
    font = {
      package = pkgs.nerd-fonts.jetbrains-mono;
      name = "JetBrainsMono Nerd Font";
      size = 12;
    };
  };
}
