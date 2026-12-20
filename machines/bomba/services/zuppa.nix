# Zuppa: music organizer, replaces Lidarr (https://github.com/Superredstone/Zuppa)
# Download clients and indexers are set in its web UI; the library path is set here.
{ config, pkgs, ... }:
let
  port = 8022;
  uid = 820;
  nixflixDir = "/var/lib/nixflix";
  # Inside the nixflix mount, not its own one: hardlinks fail across mounts even on one filesystem
  libraryDir = "${nixflixDir}/media/music";
  psql = "${pkgs.util-linux}/bin/runuser -u zuppa -- ${config.services.postgresql.package}/bin/psql -d zuppa -tAc";
in
{
  # Fixed uid so the container can run as it and Postgres peer auth maps it to the zuppa role.
  # Group media, like Lidarr, to hardlink qBittorrent's downloads and write into the library.
  users.users.zuppa = {
    inherit uid;
    isSystemUser = true;
    group = "media";
  };

  services.postgresql = {
    enable = true;
    ensureDatabases = [ "zuppa" ];
    ensureUsers = [
      {
        name = "zuppa";
        ensureDBOwnership = true;
      }
    ];
  };

  virtualisation.oci-containers.containers.zuppa = {
    image = "ghcr.io/superredstone/zuppa:nightly";
    user = "${toString uid}:${toString config.users.groups.media.gid}";
    environment = {
      DATABASE_URL = "postgres://zuppa@localhost/zuppa?host=/run/postgresql";
      BIND = "127.0.0.1:${toString port}";
    };
    volumes = [
      "/run/postgresql:/run/postgresql"
      # Same path inside and out, so the paths qBittorrent reports resolve, and one mount so hardlinks work
      "${nixflixDir}:${nixflixDir}"
    ];
    extraOptions = [ "--network=host" ];
    log-driver = "journald";
  };

  systemd.services.podman-zuppa = {
    after = [ "postgresql-setup.service" ];
    requires = [ "postgresql-setup.service" ];
    # Zuppa keeps the library path in its settings table (default /data/music, outside the mounts).
    # Wait for its migrations to create the table, then set it; this overrides a change made in the UI.
    postStart = ''
      for _ in $(seq 60); do
        [ "$(${psql} "SELECT to_regclass('settings') IS NOT NULL")" = t ] && break
        sleep 1
      done
      ${psql} "INSERT INTO settings (key, value) VALUES ('library.path', '${libraryDir}')
        ON CONFLICT (key) DO UPDATE SET value = EXCLUDED.value"
    '';
  };
}
