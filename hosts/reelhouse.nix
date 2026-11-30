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

  # Headless box: mkForce the desktop defaults in core.nix (they are plain values).
  hardware.bluetooth.enable = lib.mkForce false;
  hardware.graphics.enable = lib.mkForce false;
  networking.networkmanager.enable = lib.mkForce false;
  services.devmon.enable = lib.mkForce false;
  services.gvfs.enable = lib.mkForce false;
  services.udisks2.enable = lib.mkForce false;
  services.hardware.bolt.enable = lib.mkForce false;

  # No TPM on this host.
  boot.initrd.systemd.tpm2.enable = lib.mkForce false;

  # Static address assigned by the provider. Do not change it.
  networking.useDHCP = false;
  networking.interfaces.eno0.ipv4.addresses = [ { address = "95.211.42.27"; prefixLength = 27; } ];
  networking.defaultGateway = "95.211.42.30";

  # Remote LUKS unlock: systemd initrd SSH on the same address.
  boot.initrd.network = {
    enable = true;
    ssh = {
      enable = true;
      hostKeys = [ "/etc/secrets/initrd/ssh_host_ed25519_key" ];
      authorizedKeys = [
        ''command="systemctl default" ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIENaV7GRpmpDbLOYGyFmX/na3HGivP6NLz27bA6eCfH2 kiera''
        ''command="systemctl default" ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAILXVw3wVX8kWLfkgAhbr8OmfS/vOeI87WqKGZFCG9TkK hiwired''
      ];
    };
  };
  boot.initrd.systemd.network = {
    enable = true;
    networks."05-eth0" = {
      matchConfig.Name = "eth0";
      address = [ "95.211.42.27/27" ];
      routes = [ { Gateway = "95.211.42.30"; } ];
      linkConfig.RequiredForOnline = "routable";
    };
    networks."10-eno0" = {
      matchConfig.Name = "eno0";
      address = [ "95.211.42.27/27" ];
      routes = [ { Gateway = "95.211.42.30"; } ];
      linkConfig.RequiredForOnline = "routable";
    };
  };

  # mdadm must be assembled before the LUKS unlock prompt.
  boot.swraid.enable = true;

  # The NIC driver must be in initrd or remote unlock has no interface.
  boot.initrd.availableKernelModules = [ "e1000e" ];
  boot.initrd.kernelModules = [ "e1000e" ];

  # BIOS/legacy firmware on this host: install i386-pc GRUB to every disk's
  # EF02 partition. /boot stays unencrypted so no console passphrase is needed.
  # Also install an EFI fallback and serial console for IPMI SOL visibility.
  boot.kernelParams = [ "console=ttyS0,115200n8" ];
  boot.loader.systemd-boot.enable = lib.mkForce false;
  boot.loader.efi = {
    efiSysMountPoint = "/boot";
    canTouchEfiVariables = false;
  };
  boot.loader.grub = {
    enable = true;
    efiSupport = false;
    enableCryptodisk = true;
    extraConfig = ''
      serial --unit=0 --speed=115200
      terminal_input serial
      terminal_output serial
    '';
    # disko generates boot.loader.grub.devices from the EF02 partitions
  };

  # No sleep states on a server.
  systemd.targets.sleep.enable = false;
  systemd.targets.suspend.enable = false;
  systemd.targets.hibernate.enable = false;
  systemd.targets.hybrid-sleep.enable = false;

  networking.firewall.allowedTCPPorts = [ 22 ];

  home-manager.users.user = import ../modules/home-manager/base.nix;
}
