{ config, pkgs, ... }:
let
  cfg = config.services.forgejo;
in
{
  services.forgejo = {
    enable = true;
    package = pkgs.forgejo;
    # SSH clone URLs become git@git.patrickcanal.it:<owner>/<repo>.git
    user = "git";
    group = "git";
    database = {
      type = "sqlite3";
      user = "git";
    };
    lfs.enable = true;
    settings = {
      server = {
        DOMAIN = "git.patrickcanal.it";
        ROOT_URL = "https://git.patrickcanal.it/";
        HTTP_ADDR = "127.0.0.1";
        HTTP_PORT = 8021;
        SSH_DOMAIN = "git.patrickcanal.it";
      };
      service.DISABLE_REGISTRATION = true;
      session.COOKIE_SECURE = true;
      actions = {
        ENABLED = true;
        DEFAULT_ACTIONS_URL = "https://code.forgejo.org";
      };
    };
  };

  # The forgejo module only creates its user when it is named "forgejo".
  users.users.git = {
    home = cfg.stateDir;
    useDefaultShell = true;
    group = "git";
    isSystemUser = true;
  };
  users.groups.git = { };

  services.forgejo-runner.instances.bomba = {
    enable = true;
    settings = {
      runner.labels = [ "native:host" ];
      server.connections.default = {
        url = cfg.settings.server.ROOT_URL;
        uuid = "ed23b842-c6c5-4ca2-8c54-da9d212818fe";
      };
    };
    secrets.server.connections.default.token_url = config.sops.secrets.forgejo_registration_token.path;
    hostPackages = with pkgs; [
      bash
      coreutils
      curl
      gawk
      gnused
      nodejs
      wget
      nix
    ];
  };
}
