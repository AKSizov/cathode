{ config, inputs, lib, pkgs, ... }:
{
  imports = [
    ./audio.nix
    ./greetd.nix
    inputs.noctalia.nixosModules.default
  ];

  # Noctalia v5 system-wide — enables recommended desktop services
  programs.noctalia = {
    enable = true;
    recommendedServices.enable = true;  # NetworkManager, Bluetooth, UPower, power-profiles-daemon
  };

  # Desktop environment packages
  environment.systemPackages = with pkgs; [
    hyprpolkitagent
    nautilus
    gparted
  ];

  # Required for Home Manager xdg.portal to work properly
  environment.pathsToLink = [
    "/share/applications"
    "/share/xdg-desktop-portal"
  ];

  # Tap Tab -> Tab, hold Tab -> Super. tap-hold-press resolves on the next
  # keypress, so Super+key chords don't wait out the timeout. f24 is the
  # documented no-op wrapper for Linux tap-hold key-repeat quirks.
  # Config is inline: the NixOS module generates and checks it at build time.
  services.kanata = {
    enable = true;
    keyboards.default = {
      extraDefCfg = "process-unmapped-keys yes";
      config = ''
        (defsrc tab)
        (deflayer base
          (multi f24 (tap-hold-press 0 200 tab lmet))
        )
      '';
    };
  };

  # Fonts
  fonts = {
    packages = with pkgs; [
      # Nerd Fonts
      nerd-fonts.fira-code
      nerd-fonts.symbols-only
      
      # Icons
      material-design-icons
      font-awesome
      
      # Language support (CJK, Arabic, etc.) + Emoji
      noto-fonts
      noto-fonts-cjk-sans
      noto-fonts-cjk-serif
      noto-fonts-color-emoji
      
      # UI
      inter
      roboto
    ];

    fontconfig = {
      defaultFonts = {
        monospace = [ "FiraCode Nerd Font Mono" "Noto Sans Mono CJK SC" "Symbols Nerd Font" "Noto Color Emoji" ];
        sansSerif = [ "Inter" "Noto Sans CJK SC" "Noto Color Emoji" ];
        serif = [ "Noto Serif" "Noto Serif CJK SC" ];
        emoji = [ "Noto Color Emoji" ];
      };
      
      hinting.enable = true;
      hinting.style = "slight";  # or "medium" if you prefer sharper
    };
  };

  # XDG portal configuration for Hyprland
  # Enables screen sharing, file dialogs, etc.
  xdg.portal = {
    enable = true;
    extraPortals = with pkgs; [
      xdg-desktop-portal-hyprland
    ];
  };

  # Security and authentication
  security.rtkit.enable = true;
  security.polkit.enable = true;

  # GNOME Keyring — unlock on login via PAM
  services.gnome.gnome-keyring.enable = true;
  security.pam.services.greetd.enableGnomeKeyring = true;
  security.pam.services.login.enableGnomeKeyring = true;

  # Desktop services
  services.libinput.enable = true;
  services.ollama.enable = true;
  services.ananicy = {
    enable = true;
    package = pkgs.ananicy-cpp;
    rulesProvider = pkgs.ananicy-rules-cachyos;
  };

  # Fingerprint — PAM vs Noctalia split. nixpkgs' fprintd module defaults
  # fprintAuth ON for every PAM service when fprintd is enabled. Noctalia v5
  # drives fprintd itself over D-Bus and the two can't share the sensor
  # (noctalia#3277). Split:
  #   login  OFF — Noctalia owns the lock screen (D-Bus, not PAM)
  #   greetd OFF — fingerprint there succeeds WITHOUT a password, so
  #                PAM_AUTHTOK is never set and pam_gnome_keyring (which needs
  #                the password) can't unlock the keyring -> stray "unlock
  #                keyring" prompt after every fingerprint boot. Password at
  #                boot is the only path that unlocks the keyring.
  #   sudo   ON   — PAM owns sudo; fingerprint for elevated commands
  # Both inert without fprintd (mkIf).
  security.pam.services.login.fprintAuth = lib.mkIf config.services.fprintd.enable false;
  security.pam.services.greetd.fprintAuth = lib.mkIf config.services.fprintd.enable false;
  security.pam.services.sudo.fprintAuth = lib.mkIf config.services.fprintd.enable true;

  # Bluetooth
  hardware.bluetooth.powerOnBoot = false;
}
