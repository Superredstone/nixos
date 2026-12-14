{ lib, ... }:
let
  fqdn = "mail.patrickcanal.it";
in
{
  # nixos-mailserver requires a local DNSSEC-validating resolver; binds 127.0.0.1 only, AdGuard keeps the LAN IP
  services.unbound.enable = true;

  security.acme = {
    acceptTerms = true;
    certs."mail.patrickcanal.it" = {
      # HTTP-01 challenges are served by the http://mail.patrickcanal.it vhost in caddy.nix
      webroot = "/var/lib/acme/acme-challenge";
    };
  };

  # Gmail hates me
  services.postfix.settings.main.inet_protocols = "ipv4";

  # Let containers on the default podman network (podman0, e.g. Fluxer) relay without auth via host.containers.internal:25
  services.postfix.settings.main.mynetworks = [
    "127.0.0.0/8"
    "[::1]/128"
    "10.88.0.0/16"
  ];

  # Treat podman0 like localhost in rspamd too: skips spam checks and DKIM-signs relayed mail
  services.rspamd.overrides."options.inc".text = lib.mkForce "local_addrs = [::1/128, 127.0.0.0/8, 10.88.0.0/16]";

  mailserver = {
    enable = true;
    listeners.submission.enable = true;
    listeners.submissions.enable = true;
    stateVersion = 5;
    fqdn = fqdn;
    domains = [ "patrickcanal.it" ];

    # Reference the existing ACME configuration created by nginx
    x509.useACMEHost = fqdn;

    # A list of all login accounts. To create the password hashes, use
    # nix-shell -p mkpasswd --run 'mkpasswd -s'
    accounts = {
      "me@patrickcanal.it" = {
        hashedPassword = "$y$j9T$zEKbsELY3HcPZq9CH6bSe0$T9syGTl9haNhjS5SNjDbrY5uoN5z/LCYEmbFowFcAP/";

        # Additional addresses delivered to this mailbox
        aliases = [
          "postmaster@patrickcanal.it"
          "io@patrickcanal.it"
        ];
      };
      "auth@patrickcanal.it" = {
        hashedPassword = "$y$j9T$JqqefR6flaaJBRjD4KVZc1$QM6h4Spr5.yn/FuIT.ydTV22daEbiVd8ZprV/POtPgB";
      };
      "spotify@patrickcanal.it" = {
        hashedPassword = "$y$j9T$l2WgZXWJ0F6chBhGW4RwI0$/IURShZgPKU90StBtKwND9k4KDGix1toIeUuhJ9gfQ/";
        aliases = [ ] ++ builtins.genList (i: "spotify-${toString i}@patrickcanal.it") 101;
      };
      "test@patrickcanal.it" = {
        hashedPassword = "$y$j9T$Bgf1W.OSUZg8jcT7IVz0Q/$gsld9qhZGfYCSq413Td1Yh.oT8I37LDSbmU3fHhsQ.B";
      };
      "job@patrickcanal.it" = {
        hashedPassword = "$y$j9T$lUojv.SSmUXY6Y8z8rc30/$pY2MDo.TfQw1dnDS8NZ0j2BqjceJGZieY6cADum0PPA";
      };
      "all@patrickcanal.it" = {
        hashedPassword = "$y$j9T$bHfRKx3Wsu7uAIvx4VrZn1$BUCFFIJzETniHMll.7ThAd412w0YuCw/6i1KnjmWo7/";
        catchAll = [ "patrickcanal.it" ];
      };
    };
  };
}
