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
        ansible
        bat
        bintools
        btop
        bun
        busybox
        devenv
        dig
        distrobox
        dua
        fd
        file
        fish
        fzf
        gh
        git
        gitea-cli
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
        # The only and one great editor improved even further, recolored by noctalia's neovim template
        (
          if builtins.elem "umbriel" currentSystemDe then
            inputs.nixvim.packages.${stdenv.hostPlatform.system}.default.extend {
              extraPlugins = [ vimPlugins.base16-nvim ];
              # catppuccin hardcodes neo-tree/lualine colors; let the noctalia base16 palette be the only scheme
              colorscheme = lib.mkForce null;
              # onedark's setup calls load(), which applies it regardless of `colorscheme`
              colorschemes.onedark.enable = lib.mkForce false;
              # lualine's base16 theme reads base16-nvim's palette; "auto" renders white here
              plugins.lualine.settings.options.theme = "base16";
              # themable sets bufferline's groups as defaults, so a reload can't replace the startup colors
              plugins.bufferline.settings.options.themable = false;
              extraConfigLuaPost = ''
                -- packaged nvim doesn't search ~/.config/nvim/lua; the generated file require()s itself on SIGUSR1 reload
                package.path = vim.fn.stdpath("config") .. "/lua/?.lua;" .. package.path
                local ok, matugen = pcall(require, "matugen")
                if ok then matugen.setup() end
                -- lualine (and other plugins) rebuild their colors on ColorScheme, which base16 setup doesn't fire
                local function notify()
                  vim.api.nvim_exec_autocmds("ColorScheme", {})
                  -- lualine caches its theme module; drop it and re-apply the current config
                  package.loaded["lualine.themes.base16"] = nil
                  local lualine = require("lualine")
                  lualine.setup(lualine.get_config())
                end
                if ok then notify() end
                local sig = vim.uv.new_signal()
                -- registered after matugen's own SIGUSR1 handler, and scheduled twice, so it runs after the reload
                sig:start("sigusr1", function() vim.schedule(function() vim.schedule(notify) end) end)
              '';
            }
          else
            inputs.nixvim.packages.${stdenv.hostPlatform.system}.default
        )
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
