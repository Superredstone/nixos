{ pkgs, ... }:
{
  services = {
    flatpak.enable = true;
    printing.enable = true;
    # Required for piper to work
    ratbagd.enable = true;
    journald.settings.Journal.SystemMaxUse = "500M";
    xserver.videoDrivers = [ "nvidia" ];
    udev = {
      enable = true;
      packages = with pkgs; [ via ];
    };
  };

  # Keep gpg-agent keys unlocked until logout (~400 days)
  programs.gnupg.agent.settings = {
    default-cache-ttl = 34560000;
    max-cache-ttl = 34560000;
    default-cache-ttl-ssh = 34560000;
    max-cache-ttl-ssh = 34560000;
    allow-preset-passphrase = true;
  };

  # Unlock GPG keys listed in ~/.pam-gnupg with the login password (passphrase must match)
  security.pam.services = {
    greetd.gnupg.enable = true;
    login.gnupg.enable = true;
  };
}
