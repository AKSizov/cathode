{ inputs, lib, ... }:
{
  imports = [
    ./default.nix
    ../modules/nixos/core.nix
    ../modules/nixos/users.nix
    inputs.disko.nixosModules.disko
    ./reelhouse-disko.nix
  ];

  networking.hostName = "reelhouse";
  system.stateVersion = lib.mkDefault "26.05";

  # Headless box: undo the desktop defaults in core.nix.
  hardware.bluetooth.enable = false;
  hardware.graphics.enable = false;
  networking.networkmanager.enable = false;
  services.devmon.enable = false;
  services.gvfs.enable = false;
  services.udisks2.enable = false;
  services.hardware.bolt.enable = false;

  # No TPM on this host.
  boot.initrd.systemd.tpm2.enable = false;

  # Address/gateway come from SeedHost; keep DHCP until the live box is checked.
  networking.useDHCP = true;

  # mdadm must be assembled before the LUKS unlock prompt.
  boot.swraid.enable = true;

  # Removable EFI boot, same pattern as grassblock.
  boot.loader.systemd-boot.enable = false;
  boot.loader.efi = {
    efiSysMountPoint = "/boot/efi";
    canTouchEfiVariables = false;
  };
  boot.loader.grub = {
    enable = true;
    efiSupport = true;
    device = "nodev";
    efiInstallAsRemovable = true;
  };

  # No sleep states on a server.
  systemd.targets.sleep.enable = false;
  systemd.targets.suspend.enable = false;
  systemd.targets.hibernate.enable = false;
  systemd.targets.hybrid-sleep.enable = false;

  networking.firewall.allowedTCPPorts = [ 22 ];

  home-manager.users.user = import ../modules/home-manager/base.nix;
}
