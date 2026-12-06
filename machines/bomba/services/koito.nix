{ pkgs, ... }:
{
  services.koito = {
    enable = true;
    package = pkgs.koito.overrideAttrs (oldAttrs: {
      src = pkgs.applyPatches {
        name = "koito-src-patched";
        src = oldAttrs.src;
        patches = [ ../../../patches/koito/show-current-year.patch ];
      };
    });
    environment = {
      KOITO_BIND_ADDR = "127.0.0.1";
      KOITO_LISTEN_PORT = 8019;
    };
  };
}
