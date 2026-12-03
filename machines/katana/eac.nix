{ config, lib, ... }:
{
  imports = [ ../../modules/eac ];

  eac = {
    enable = true;
    kmps = [ "nvidia-open" ];
    shim = true; # firmware cannot enroll custom keys
  };

  # Userspace must match the openSUSE-signed nvidia-open KMP pinned in modules/eac/opensuse/sources.nix.
  hardware.nvidia.package = lib.mkForce (config.boot.kernelPackages.nvidiaPackages.mkDriver {
    version = "620.70.06";
    sha256_64bit = "sha256-KRGOOr0IwHVZvMo9nHYjjQOUkK8DYqLlvPy+cgSv1LE=";
    openSha256 = lib.fakeHash; # unused: the kernel module comes from the KMP
    settingsSha256 = "sha256-CFBRmXFJ9eAf5BRlHMBolahz1Pshr9giI7zcZC29oZ8=";
    persistencedSha256 = "sha256-FpGzhArrvR1nEt8lKDzNEnbvHvGP36gL1dINvpDAkpA=";
  });
}
