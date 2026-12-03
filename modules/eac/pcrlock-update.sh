# Rebuilds the systemd-pcrlock TPM2 policy that LUKS volumes are bound to: PCR 4 (boot
# manager and kernel), 7 (Secure Boot state and signing authority) and 9 (kernel command
# line and initrd), for the running boot plus the newest installed entries that fit. openSUSE's
# systemd-boot does not verify the initrd, so PCR 9 is what keeps a modified initrd from
# unlocking the disk. A copy of the policy goes to the ESP for the initrd to read.
#
# Usage: eac-pcrlock-update [--create]. Without --create it only refreshes an existing
# policy, so it is a no-op before enrollment.
pcrlock=$systemd/lib/systemd/systemd-pcrlock
state=/var/lib/systemd/pcrlock.json
create=
[ "${1-}" = --create ] && create=1

if [ -z "$create" ] && [ ! -e "$state" ]; then exit 0; fi

# Secure Boot state and authority are read from the running boot; refuse to bless anything
# else than the chain the policy is meant for.
efivar() { tail -c +5 "/sys/firmware/efi/efivars/$1" 2>/dev/null | tr -d '\0'; }
sb=$(od -An -t u1 -j4 -N1 /sys/firmware/efi/efivars/SecureBoot-8be4df61-93ca-11d2-aa0d-00e098032b8c 2>/dev/null | tr -d ' ')
image=$(efivar LoaderImageIdentifier-4a67b082-0a4c-41cf-b6c7-440b29bb8c4f)
if [ "$sb" != 1 ] || [ -z "$image" ] || ! cmp -s "$opensuse_sdboot" "$esp${image//\\//}"; then
  echo "eac-pcrlock-update: not booted with Secure Boot through openSUSE's systemd-boot; TPM2 policy left unchanged" >&2
  exit 1
fi

c=$(mktemp -d)
trap 'rm -rf "$c"' EXIT

# Only the success variants of the separators: the error ones never occur on a working
# boot and would double the alternatives of PCR 4 and 7.
cp -r "$systemd/lib/pcrlock.d/350-action-efi-application.pcrlock" \
  "$systemd/lib/pcrlock.d/700-action-efi-exit-boot-services.pcrlock.d" "$c/"
cp "$systemd/lib/pcrlock.d/400-secureboot-separator.pcrlock.d/300-0x00000000.pcrlock" "$c/400-secureboot-separator.pcrlock"
cp "$systemd/lib/pcrlock.d/500-separator.pcrlock.d/300-0x00000000.pcrlock" "$c/500-separator.pcrlock"
mkdir "$c"/{650-kernel,710-kernel-cmdline,720-kernel-initrd}.pcrlock.d

"$pcrlock" lock-secureboot-policy --pcrlock="$c/240-secureboot-policy.pcrlock"
"$pcrlock" lock-secureboot-authority --pcrlock="$c/620-secureboot-authority.pcrlock"
"$pcrlock" lock-pe --pcr=4 "$opensuse_sdboot" --pcrlock="$c/610-boot-loader.pcrlock"

count() {
  set -- "$c/$1.pcrlock.d"/*.pcrlock
  echo $#
}

# Adds one boot path unless that would exceed pcrlock's limit of 8 alternatives per PCR.
# PCR 9 has one alternative per command line and initrd combination. Variants are named
# by content, so identical ones collapse.
add() { # kernel, command line file (empty: the running boot's), initrd
  local t=$c/try new=() f dest sum
  rm -rf "$t"
  mkdir "$t"
  "$pcrlock" lock-pe --pcr=4 "$1" --pcrlock="$t/650-kernel"
  "$pcrlock" lock-kernel-cmdline ${2:+"$2"} --pcrlock="$t/710-kernel-cmdline"
  "$pcrlock" lock-kernel-initrd "$3" --pcrlock="$t/720-kernel-initrd"
  for f in "$t"/*; do
    sum=$(sha256sum <"$f")
    dest=$c/${f##*/}.pcrlock.d/${sum%% *}.pcrlock
    if [ ! -e "$dest" ]; then
      cp "$f" "$dest"
      new+=("$dest")
    fi
  done
  rm -rf "$t"
  if [ "$(count 650-kernel)" -gt 8 ] || [ $(($(count 710-kernel-cmdline) * $(count 720-kernel-initrd))) -gt 8 ]; then
    rm -f "${new[@]}"
    return 1
  fi
}

# The running boot must match the policy, or pcrlock drops the PCRs; the NixOS installer
# may already have removed its entry.
add /run/booted-system/kernel "" /run/booted-system/initrd

# Newest entries first: older generations past the limit fall back to the passphrase.
grep -H '^version ' "$esp"/loader/entries/nixos-*.conf | sort -t' ' -k2,2nr | cut -d: -f1 |
  while read -r entry; do
    name=$(basename "$entry" .conf)
    linux=$(sed -n 's/^linux //p' "$entry")
    initrd=$(sed -n 's/^initrd //p' "$entry")
    options=$(sed -n 's/^options //p' "$entry")
    if [ -z "$linux" ] || [ "$(printf '%s\n' "$initrd" | grep -c .)" != 1 ]; then
      echo "eac-pcrlock-update: skipping $name: expected one linux and one initrd line" >&2
      continue
    fi
    # systemd-boot passes the initrd path, with backslashes, ahead of the entry's options.
    printf 'initrd=%s %s' "${initrd//\//\\}" "$options" >"$c/cmdline"
    add "$esp$linux" "$c/cmdline" "$esp$initrd" ||
      echo "eac-pcrlock-update: $(sed -n 's/^title //p' "$entry") not covered (policy full); it will ask for the passphrase" >&2
  done
rm -f "$c/cmdline"

"$pcrlock" make-policy --components="$c" --pcr=4 --pcr=7 --pcr=9 --strict=yes

cp "$state" "$esp/loader/eac-pcrlock.json.tmp"
mv "$esp/loader/eac-pcrlock.json.tmp" "$esp/loader/eac-pcrlock.json"
sync -f "$esp/loader/eac-pcrlock.json"
