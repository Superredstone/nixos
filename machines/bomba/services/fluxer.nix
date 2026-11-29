{ ... }:
{
  virtualisation.oci-containers.containers.fluxer = {
    image = "ghcr.io/fluxerapp/fluxer:2026.1129.154549";
    environment = {
      FLUXER_INSTALL_METHOD = "compose";
      FLUXER_DOMAIN = "fluxer.patrickcanal.it";
      FLUXER_EDGE_MODE = "proxy"; # Caddy terminates TLS
      FLUXER_SEARCH_ENGINE = "none";
      # Home network behind NAT: LiveKit must advertise the public IP or calls/screen share fail.
      # FLUXER_LIVEKIT_NODE_IP = "<public IPv4>";
    };
    ports = [
      "127.0.0.1:8030:8080"
      "7881:7881/tcp" # LiveKit media (voice, video, screen share)
      "7882:7882/udp"
    ];
    volumes = [ "fluxer-data:/var/lib/fluxer" ];
    extraOptions = [ "--stop-timeout=130" ];
    log-driver = "journald";
  };

  networking.firewall = {
    allowedTCPPorts = [ 7881 ];
    allowedUDPPorts = [ 7882 ];
  };
}
