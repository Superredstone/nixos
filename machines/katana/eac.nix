{ config, lib, ... }:
{
  imports = [ ../../modules/eac ];

  eac = {
    enable = true;
    kmps = [ "nvidia-open" ];
    shim = true; # firmware cannot enroll custom keys
    tpm2Unlock = {
      enable = true;
      devices = [
        "luks-1a5ef40f-3c13-4efb-ae65-da42d4bf30ef" # root
        "luks-563ebcd9-614b-460f-af9a-5cf1d9c8bef5" # swap
      ];
    };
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
