{ currentSystemDe, ... }:
{
  programs.zellij = {
    enable = true;
    settings = {
      show_startup_tips = false;
      # noctalia's zellij template writes themes/noctalia.kdl on niri/umbriel hosts
      theme =
        if builtins.elem "niri" currentSystemDe || builtins.elem "umbriel" currentSystemDe then
          "noctalia"
        else
          "catppuccin-mocha";
    };
  };
}
