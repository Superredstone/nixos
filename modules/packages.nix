{
  pkgs,
  pkgs-small,
  pkgs-25-11,
  lib,
  gamingSystem,
  workSystem,
  currentSystemDe,
  inputs,
  ...
}:
{
  imports = [
    ./programs
  ];

  nixpkgs.config.allowUnfree = true;

  programs.appimage = {
    enable = true;
    binfmt = true;
    # .NET AppImage games (e.g. from quiver-launcher) need ICU
    package = pkgs.appimage-run.override { extraPkgs = p: [ p.icu ]; };
  };

  environment.systemPackages =
    with pkgs;
    let
      basePackages = [
        # CLI utils
        android-tools
        bat
        bintools
        btop
        bun
        busybox
        dig
        distrobox
        dua
        fd
        file
        fish
        fzf
        gh
        git
        gitlab-ci-local
        glab
        gnumake
        htop
        inputs.llm-agents.packages.${stdenv.hostPlatform.system}.claude-code
        jq
        just
        killall
        krabby
        lazygit
        nixpkgs-review
        nmap
        nodejs
        opencode
        openssl
        openvpn
        pinentry-tty
        pkgs-small.devenv
        pre-commit
        python3
        ripgrep
        rsync
        sops
        tldr
        tree
        unzip
        wget
        zip
        zoxide
        zulu

        # Man pages
        man-pages

        vim # The only and one great editor
        inputs.nixvim.packages.${stdenv.hostPlatform.system}.default # The only and one great editor improved even further
      ];

      guiPackages = lib.optionals (!(builtins.elem "none" currentSystemDe)) [
        android-studio
        bazaar
        firefox
        fladder
        fluffychat
        ghidra
        gimp
        inputs.llm-agents.packages.${stdenv.hostPlatform.system}.claude-desktop
        inputs.nixpkgs-master.legacyPackages.${stdenv.hostPlatform.system}.rufin
        libreoffice
        mpv
        nextcloud-client
        obs-studio
        qbittorrent
        seahorse
        telegram-desktop
        thunderbird
        vlc
        vulkan-tools
        wl-clipboard
        xwayland-satellite
      ];

      gamingPackages = lib.optionals gamingSystem [
        cura-appimage
        heroic
        prismlauncher
        quiver-launcher
        satisfactorymodmanager
      ];

      workPackages = lib.optionals workSystem [
        ansible
      ];

      plasmaPackages = lib.optionals (builtins.elem "plasma" currentSystemDe) [
        kdePackages.wallpaper-engine-plugin
      ];

      gnomePackages = lib.optionals (builtins.elem "gnome" currentSystemDe) [
        blackbox-terminal
        gnome-tweaks
        gnomeExtensions.appindicator
        gnomeExtensions.caffeine
        gnomeExtensions.dash-to-dock
        gnomeExtensions.wallpaper-slideshow
      ];

      niriPackages =
        lib.optionals (builtins.elem "niri" currentSystemDe || builtins.elem "umbriel" currentSystemDe)
          [
            gnome-keyring
            loupe
            nautilus
            noctalia
            papers
          ];
    in
    basePackages
    ++ guiPackages
    ++ gamingPackages
    ++ workPackages
    ++ plasmaPackages
    ++ gnomePackages
    ++ niriPackages;

}
