# Easy Anti-Cheat Linux v2 only trusts boot chains and kernel modules signed by keys on
# Epic's well-known list. This boots openSUSE Tumbleweed's signed systemd-boot, kernel
# and KMPs unmodified, with the NixOS initrd and userspace on top.
# Firmware db: own sbctl keys + Microsoft + openSUSE Secure Boot CA.
{
  config,
  lib,
  pkgs,
  utils,
  ...
}: let
  cfg = config.eac;
  sources = import ./opensuse/sources.nix;
  misc = pkgs.callPackage ./opensuse/misc.nix {inherit sources;};
  kernel = pkgs.callPackage ./opensuse/kernel.nix {
    inherit sources;
    inherit (misc) opensuseCA;
    inherit (cfg) kmps;
    # Otherwise callPackage fills it from `pkgs.kernelPatches`.
    kernelPatches = [];
  };
  esp = config.boot.loader.efi.efiSysMountPoint;
  sdboot = "${misc.opensuseSystemdBoot}/systemd-bootx64.efi";

  shim = misc.opensuseShim;

  # NixOS's installer copies kernels unmodified, so their signatures survive, but bootctl
  # installs nixpkgs' unsigned systemd-boot.
  # With `shim`, shim lives in EFI/opensuse with openSUSE's systemd-boot next to it as
  # grub.efi, booted by its own firmware entry: bootctl fails on any non-systemd-boot
  # binary at its own paths, so those keep systemd-boot.
  installSignedSystemdBoot = pkgs.writeShellApplication {
    name = "install-opensuse-systemd-boot";
    runtimeInputs = with pkgs; [coreutils diffutils gnugrep gnused util-linux efibootmgr];
    text = ''
      put() {
        cmp -s "$1" "$2" && return
        cp "$1" "$2.tmp"
        mv "$2.tmp" "$2"
        sync -f "$2"
      }
      for dest in ${esp}/EFI/systemd/systemd-bootx64.efi ${esp}/EFI/BOOT/BOOTX64.EFI; do
        # Like bootctl, leave a fallback loader that is not systemd-boot alone.
        # (shim matched too: an earlier layout put it here.)
        grep -qa 'LoaderInfo: systemd-boot' "$dest" 2>/dev/null || cmp -s ${shim}/shim.efi "$dest" || continue
        put ${sdboot} "$dest"
        rm -f "$(dirname "$dest")"/{grub,MokManager}.efi
      done
    '' + lib.optionalString cfg.shim ''
      mkdir -p ${esp}/EFI/opensuse
      put ${sdboot} ${esp}/EFI/opensuse/grub.efi
      put ${shim}/MokManager.efi ${esp}/EFI/opensuse/MokManager.efi
      put ${shim}/shim.efi ${esp}/EFI/opensuse/shim.efi
    '' + lib.optionalString (cfg.shim && config.boot.loader.efi.canTouchEfiVariables) ''
      if ! efibootmgr | grep -q 'EAC shim'; then
        src=$(readlink -f "$(findmnt -no SOURCE ${esp})")
        # -c puts the new entry first in BootOrder.
        efibootmgr -q -c -d "/dev/$(lsblk -no PKNAME "$src")" -p "$(cat "/sys/class/block/$(basename "$src")/partition")" \
          -L 'EAC shim' -l '\EFI\opensuse\shim.efi'
      fi
      # bootctl moves "Linux Boot Manager" first; without shim the firmware rejects it.
      shimnum=$(efibootmgr | sed -n 's/^Boot\([0-9A-F]\{4\}\)\* EAC shim.*/\1/p' | head -1)
      order=$(efibootmgr | sed -n 's/^BootOrder: //p')
      case "$order" in
        "$shimnum"*) ;;
        *) efibootmgr -q -o "$(echo "$shimnum,$order" | sed "s/,$shimnum//g; s/,$//")" ;;
      esac
    '';
  };

  eacCheck = pkgs.writeShellApplication {
    name = "eac-check";
    runtimeInputs = with pkgs; [coreutils diffutils gnugrep mokutil config.systemd.package];
    runtimeEnv = {
      inherit esp;
      opensuse_sdboot = sdboot;
    };
    text = builtins.readFile ./check.sh;
  };

  pcrlockUpdate = pkgs.writeShellApplication {
    name = "eac-pcrlock-update";
    runtimeInputs = with pkgs; [coreutils diffutils gnugrep gnused];
    runtimeEnv = {
      inherit esp;
      opensuse_sdboot = sdboot;
      systemd = config.systemd.package;
    };
    text = builtins.readFile ./pcrlock-update.sh;
  };

  tpm2Enroll = pkgs.writeShellApplication {
    name = "eac-tpm2-enroll";
    runtimeInputs = [pcrlockUpdate config.systemd.package];
    text = ''
      [ "$(id -u)" = 0 ] || {
        echo "eac-tpm2-enroll: run as root" >&2
        exit 1
      }
      eac-pcrlock-update --create
      devices=(${lib.escapeShellArgs (map (n: config.boot.initrd.luks.devices.${n}.device) cfg.tpm2Unlock.devices)})
      for dev in "''${devices[@]}"; do
        systemd-cryptenroll --wipe-slot=tpm2 --tpm2-device=auto --tpm2-pcrlock=/var/lib/systemd/pcrlock.json "$dev"
      done
    '';
  };

  espDevice = config.fileSystems.${esp}.device;
  cryptsetupUnits = map (n: "systemd-cryptsetup@${utils.escapeSystemdPath n}.service") cfg.tpm2Unlock.devices;

  eacServiceLibs = with pkgs; [systemd stdenv.cc.cc.lib];
in {
  options.eac = {
    enable = lib.mkEnableOption "an Easy Anti-Cheat Linux v2 compatible boot (openSUSE-signed kernel)";

    kmps = lib.mkOption {
      type = lib.types.listOf (lib.types.enum (lib.attrNames sources.kmps));
      default = ["bcachefs"];
      description = ''
        openSUSE-signed out-of-tree modules to include. `boot.extraModulePackages`
        is dropped, because those modules carry no well-known signature.
      '';
    };

    shim = lib.mkEnableOption ''
      booting through openSUSE's Microsoft-signed shim, for firmware that cannot enroll
      custom keys. Secure Boot stays on the factory keys; never enroll a MOK, EAC rejects it
    '';

    tpm2Unlock = {
      enable = lib.mkEnableOption ''
        unlocking LUKS volumes with the TPM2, bound by systemd-pcrlock to the Secure Boot state,
        signing authority, kernel command line and initrd of the installed entries.
        openSUSE's systemd-boot does not verify the initrd; this keeps a modified one from
        unlocking the disk. Enroll once with `eac-tpm2-enroll`
      '';
      devices = lib.mkOption {
        type = lib.types.listOf lib.types.str;
        description = "Names in `boot.initrd.luks.devices` to unlock with the TPM2.";
      };
    };
  };

  config = lib.mkIf cfg.enable (lib.mkMerge [
    {

      boot.kernelPackages = lib.mkForce (pkgs.linuxPackagesFor kernel);
      boot.extraModulePackages = lib.mkForce [];
      boot.kernelPatches = lib.mkForce [];
      boot.kernelParams = [
        "lockdown=integrity"
        "iommu.passthrough=0"
        "intel_iommu=on"
        "amd_iommu=on"
        "module.sig_enforce=1"
        "sysctl.kernel.kexec_load_disabled=1"
      ];
      security.lsm = ["lockdown" "integrity"];

      boot.loader.systemd-boot = {
        enable = true;
        extraInstallCommands = lib.getExe installSignedSystemdBoot;
      };

      # sbctl enrolls regular files from keys/custom/db with `enroll-keys --custom`;
      # it skips symlinks, so the CA is copied.
      systemd.tmpfiles.rules = [
        "d /var/lib/sbctl/keys/custom/db 0700 root root -"
        "C+ /var/lib/sbctl/keys/custom/db/opensuse-secureboot-ca.der - - - - ${misc.opensuseCA}/opensuse-ca.der"
        "d /usr/local/bin 0755 root root -"
        # Epic's installer writes its units and a sockets.target drop-in here and fails
        # if the directory is missing. systemd reads it, but the units declared below
        # live in /etc and take precedence.
        "d /usr/lib/systemd/system/sockets.target.d 0755 root root -"
      ];

      environment.systemPackages = [eacCheck pkgs.sbctl];

      # Epic's installer and updater gain root through pkexec, which needs a polkit agent.
      security.soteria.enable = true;

      programs.nix-ld = {
        enable = true;
        libraries = eacServiceLibs;
      };

      # NixOS does not read /usr/lib/systemd/system, where Epic's installer writes
      # these units; this is the unit text embedded in easyanticheat_eos_setup.
      systemd.sockets.easyanticheat_eos = {
        description = "Easy Anti-Cheat (Epic Online Services) - starts the anti-cheat service when a protected game launches";
        documentation = ["https://easy.ac"];
        wantedBy = ["sockets.target"];
        socketConfig.ListenSequentialPacket = "@easyanticheat_eos";
      };
      systemd.services.easyanticheat_eos = {
        description = "Easy Anti-Cheat (Epic Online Services)";
        documentation = ["https://easy.ac"];
        requires = ["easyanticheat_eos.socket"];
        startLimitIntervalSec = 10;
        startLimitBurst = 20;
        unitConfig.ConditionPathExists = "/usr/local/bin/easyanticheat_eos";
        environment = {
          EAC_MODE_SERVICE = "1";
          NIX_LD = "/run/current-system/sw/share/nix-ld/lib/ld.so";
          NIX_LD_LIBRARY_PATH = lib.makeLibraryPath eacServiceLibs;
        };
        serviceConfig = {
          ExecStart = "/usr/local/bin/easyanticheat_eos";
          Type = "notify";
          NotifyAccess = "main";
          NonBlocking = true;
          TimeoutStartSec = 10;
        };
      };
    }

    (lib.mkIf cfg.tpm2Unlock.enable {
      boot.initrd.luks.devices = lib.genAttrs cfg.tpm2Unlock.devices (_: {
        crypttabExtraOpts = ["tpm2-device=auto"];
      });

      # A Type #1 entry gets no credentials from systemd-boot, so the initrd reads the
      # policy from the ESP itself; systemd-cryptsetup looks in /run/systemd/pcrlock.json.
      # The file is only a hint for the TPM: a tampered copy can only make unlocking fail.
      boot.initrd.supportedFilesystems.vfat = true;
      boot.initrd.systemd.services.eac-pcrlock-policy = {
        description = "Load the TPM2 pcrlock policy from the ESP";
        wantedBy = cryptsetupUnits;
        before = cryptsetupUnits;
        after = ["systemd-modules-load.service"];
        unitConfig.DefaultDependencies = false;
        serviceConfig = {
          Type = "oneshot";
          RemainAfterExit = true;
        };
        script = ''
          udevadm wait --timeout=15 ${espDevice}
          mkdir -p /run/eac-esp
          mount -t vfat -o ro ${espDevice} /run/eac-esp
          cp /run/eac-esp/loader/eac-pcrlock.json /run/systemd/pcrlock.json || true
          umount /run/eac-esp
        '';
      };

      # Never fails the switch: without a fresh policy the passphrase still unlocks.
      boot.loader.systemd-boot.extraInstallCommands = lib.mkAfter ''
        ${lib.getExe pcrlockUpdate} || echo "eac: TPM2 policy not updated; new boot entries will ask for the passphrase" >&2
      '';

      environment.systemPackages = [pcrlockUpdate tpm2Enroll];
    })
  ]);
}
