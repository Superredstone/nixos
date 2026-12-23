{
  pkgs,
  currentSystemUser,
  currentSystemDe,
  config,
  ...
}:
{
  imports = [
    ./caches.nix
    ./hardware.nix
    ./keyboard.nix
    ./security.nix
    ./services.nix
  ]
  ++ (
    if !(builtins.elem "none" currentSystemDe) then
      [
        ./fonts.nix
        ./sound.nix
      ]
    else
      [ ]
  );
  time.timeZone = "Europe/Rome";

  # Select internationalisation properties.
  i18n = {
    defaultLocale = "en_US.UTF-8";
    extraLocaleSettings = {
      LC_ADDRESS = "it_IT.UTF-8";
      LC_IDENTIFICATION = "it_IT.UTF-8";
      LC_MEASUREMENT = "it_IT.UTF-8";
      LC_MONETARY = "it_IT.UTF-8";
      LC_NAME = "it_IT.UTF-8";
      LC_NUMERIC = "it_IT.UTF-8";
      LC_PAPER = "it_IT.UTF-8";
      LC_TELEPHONE = "it_IT.UTF-8";
      LC_TIME = "it_IT.UTF-8";
    };
  };

  environment.sessionVariables = {
    NIXOS_OZONE_WL = "1"; # Use Wayland when possible (this does not seem to work)
    ELECTRON_OZONE_PLATFORM_HINT = "wayland";
    GOPATH = "$HOME/.go";
  };

  # Remote servers usually lack the xterm-kitty terminfo entry
  programs.ssh.extraConfig = "SetEnv TERM=xterm-256color";

  programs.fish.enable = true; # This must be true before initializing my user
  users.users.${currentSystemUser} = {
    isNormalUser = true;
    description = "Patrick Canal";
    shell = pkgs.fish;
    hashedPasswordFile = config.sops.secrets.user_password.path;
    extraGroups = [
      "networkmanager"
      "wheel"
      "docker"
      "libvirtd"
    ];
  };

  nix.settings = {
    experimental-features = [
      "nix-command"
      "flakes"
    ];
    trusted-users = [
      "root"
      "@wheel"
      currentSystemUser
    ];
  };

  documentation.man.cache.enable = false;
  boot.tmp.cleanOnBoot = true;
}
