{
  config,
  ...
}:
{
  services.caddy = {
    enable = true;
    virtualHosts = {
      "patrickcanal.it".extraConfig = ''
        handle /.well-known/matrix/client {
          header Access-Control-Allow-Origin *
          header Content-Type application/json
          respond `{"m.homeserver":{"base_url":"https://matrix.patrickcanal.it"}}`
        }
        handle /.well-known/matrix/server {
          header Content-Type application/json
          respond `{"m.server":"matrix.patrickcanal.it:443"}`
        }
        handle {
          reverse_proxy :8011 {
            header_up Host {hostport}
            header_up X-Real-IP {remote_host}
            header_up X-Forwarded-For {header.X-Forwarded-For}
          }
        }
      '';
      "matrix.patrickcanal.it".extraConfig = ''
        reverse_proxy :8020
      '';
      "test.patrickcanal.it".extraConfig = ''
        reverse_proxy 192.168.1.126:8000
      '';
      # Plain HTTP only: serves ACME HTTP-01 challenges for the mailserver cert (see mail.nix)
      "http://mail.patrickcanal.it".extraConfig = ''
        handle /.well-known/acme-challenge/* {
          root * /var/lib/acme/acme-challenge
          file_server
        }
        respond 404
      '';
      "bubi.patrickcanal.it".extraConfig = ''
        root * /var/www/bubi
        file_server
      '';
      "vaultwarden.patrickcanal.it".extraConfig = ''
        encode zstd gzip
        reverse_proxy :8003 {
          header_up X-Real-IP {remote_host}
        }
      '';
      "git.patrickcanal.it".extraConfig = ''
        reverse_proxy :${toString config.services.forgejo.settings.server.HTTP_PORT}
      '';
      "gitea.patrickcanal.it".extraConfig = ''
        redir https://git.patrickcanal.it{uri} permanent
      '';
      "nextcloud.patrickcanal.it".extraConfig = ''
        reverse_proxy :8004
      '';
      "octoprint.patrickcanal.it".extraConfig = ''
        reverse_proxy :${toString config.services.octoprint.port}
      '';
      "navidrome.patrickcanal.it".extraConfig = ''
        reverse_proxy :${toString config.services.navidrome.settings.Port}
      '';
      "fluxer.patrickcanal.it".extraConfig = ''
        reverse_proxy 127.0.0.1:8030
      '';
      "yamtrack.patrickcanal.it".extraConfig = ''
        reverse_proxy :8014
      '';
      "actual.patrickcanal.it".extraConfig = ''
        reverse_proxy :${toString config.services.actual.settings.port}
      '';
      "inventory.patrickcanal.it".extraConfig = ''
        reverse_proxy :${toString config.services.homebox.settings.HBOX_WEB_PORT}
      '';
      "adguard.patrickcanal.it".extraConfig = ''
        reverse_proxy :8017
      '';
      "paperless.patrickcanal.it".extraConfig = ''
        reverse_proxy :8018
      '';
      "home.patrickcanal.it".extraConfig = ''
        reverse_proxy :8123
      '';
      "koito.patrickcanal.it".extraConfig = ''
        reverse_proxy :8019
      '';
      "zuppa.patrickcanal.it".extraConfig = ''
        reverse_proxy :8022
      '';
      "katana.patrickcanal.it".extraConfig = ''
        handle /.well-known/acme-challenge/* {
          reverse_proxy 192.168.1.126:8402
        }
        reverse_proxy 192.168.1.126:8061
      '';
    };
  };
}
