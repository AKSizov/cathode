{ lib, ... }:
let
  # TODO: replace with real /dev/disk/by-id names from the live box:
  #   ls -l /dev/disk/by-id/ | grep -E 'ata|SATA|nvme'
  # Never use /dev/sdX — those can reorder between boots.
  diskIds = [
    "/dev/disk/by-id/REPLACE_DISK_1"
    "/dev/disk/by-id/REPLACE_DISK_2"
    "/dev/disk/by-id/REPLACE_DISK_3"
    "/dev/disk/by-id/REPLACE_DISK_4"
  ];

  mountOpts = [ "noatime" "compress=zstd:3" "space_cache=v2" ];
in
{
  disko.devices.disk = lib.listToAttrs (lib.imap0 (i: id: {
    name = "disk${toString i}";
    value = {
      type = "disk";
      device = id;
      content = {
        type = "gpt";
        partitions = {
          ESP = {
            size = "512M";
            type = "EF00";
            content = {
              type = "mdraid";
              name = "efi";
            };
          };
          data = {
            size = "100%";
            content = {
              type = "mdraid";
              name = "data";
            };
          };
        };
      };
    };
  }) diskIds);

  disko.devices.mdadm = {
    efi = {
      type = "mdadm";
      level = 1;
      metadata = "1.0"; # firmware can read this mirror
      content = {
        type = "filesystem";
        format = "vfat";
        mountpoint = "/boot/efi";
        mountOptions = [ "umask=0077" ];
      };
    };
    data = {
      type = "mdadm";
      level = 5; # 4x4TB -> 12TB usable, one-disk fault tolerance
      content = {
        type = "luks";
        name = "reelhouse-data";
        # No keyFile: interactive unlock. No secret in the repo.
        content = {
          type = "btrfs";
          subvolumes = {
            "/root" = { mountpoint = "/"; mountOptions = mountOpts; };
            "/nix" = { mountpoint = "/nix"; mountOptions = mountOpts; };
            "/home" = { mountpoint = "/home"; mountOptions = mountOpts; };
            "/var" = { mountpoint = "/var"; mountOptions = mountOpts; };
            "/var/log" = { mountpoint = "/var/log"; mountOptions = mountOpts; };
            "/data" = { mountpoint = "/data"; mountOptions = mountOpts; };
          };
        };
      };
    };
  };
}
