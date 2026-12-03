# Easy Anti-Cheat Linux v2

Boots openSUSE Tumbleweed's signed kernel and systemd-boot, applies the lockdown, IOMMU and
module-signing settings EAC checks for, and sets up the `easyanticheat_eos` service.
Adapted from another user's config; enabled on katana in `machines/katana/eac.nix`.

## NVIDIA

With module signing enforced, the nixpkgs-built NVIDIA module won't load. katana uses
openSUSE's signed `nvidia-open` G07 KMP (620.70.06) for kernel 7.3.6-2, and pins the
userspace driver to the same version with `mkDriver` (versions must match exactly).

## Setup (katana: shim, factory keys)

katana's firmware cannot delete keys or enter Setup Mode, so it sets `eac.shim = true`:

```
firmware (factory Microsoft keys)
  -> shim.efi       Microsoft-signed, openSUSE CA built in
  -> grub.efi       openSUSE's systemd-boot, renamed (shim loads grub.efi)
  -> kernel + KMPs  openSUSE-signed
```

Each switch installs `shim.efi`, `grub.efi` and `MokManager.efi` in `EFI/opensuse/` and, if
missing, creates an `EAC shim` firmware boot entry, first in BootOrder. The bootctl paths
(`EFI/systemd`, `EFI/BOOT`) keep openSUSE's systemd-boot: NixOS's `bootctl update` fails
on any other binary there.

1. Firmware: enable TPM 2.0 and VT-d (IOMMU).
2. `just switch`.
3. Firmware: Secure Boot **enabled** on **default/factory keys**.
4. Boot, run `eac-check`.
5. Launch the game once so Epic's installer drops its service binary in `/usr/local/bin`.

If MokManager ever appears, do **not** enroll anything: EAC rejects any MOK. Reboot,
or turn Secure Boot off to recover.

### Without shim (firmware with Setup Mode)

Clear the keys into Setup Mode, `just switch`, then
`sudo sbctl create-keys && sudo sbctl enroll-keys --microsoft --custom`, enable Secure Boot
in Custom mode.

Keep a NixOS USB stick around in case the first Secure Boot boot fails.

## Caveats

- The kernel is pinned: no `linuxPackages_latest` (overridden), no other out-of-tree modules.
- Updating: run `opensuse/update.py`, then bump the NVIDIA userspace version and hashes in
  `machines/katana/eac.nix` to match the new KMP.
- `eac-pcrlock-update` measures systemd-boot, not shim; untested together with `tpm2Unlock`.
- TPM2 LUKS auto-unlock (`eac.tpm2Unlock`) is not enabled; the passphrase is still asked.
- Not verified: NVIDIA userspace 620.70.06 building in nixpkgs, PRIME offload with this setup.
