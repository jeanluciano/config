{
  config,
  inputs,
  lib,
  modulesPath,
  pkgs,
  user,
  ...
}:
{
  imports = [
    inputs.hjem.nixosModules.default
    (modulesPath + "/installer/scan/not-detected.nix")
    ./shared/common.nix
    ./shared/desktop.nix
    ./shared/nvidia.nix
    ./shared/inference.nix
    ../modules/houdini.nix
  ];

  nix.settings.trusted-users = [
    "root"
    "@wheel"
  ];

  users.users.${user.name} = {
    isNormalUser = true;
    description = user.fullName;
    extraGroups = [
      "networkmanager"
      "wheel"
      "uinput"
      "input"
      "docker"
      "dialout"
    ];
    shell = pkgs.zsh;
    linger = true;
    packages = with pkgs; [
      thunderbird
    ];
  };

  networking.networkmanager.enable = true;
  time.timeZone = "America/Chicago";

  i18n.defaultLocale = "en_US.UTF-8";
  i18n.extraLocaleSettings = {
    LC_ADDRESS = "en_US.UTF-8";
    LC_IDENTIFICATION = "en_US.UTF-8";
    LC_MEASUREMENT = "en_US.UTF-8";
    LC_MONETARY = "en_US.UTF-8";
    LC_NAME = "en_US.UTF-8";
    LC_NUMERIC = "en_US.UTF-8";
    LC_PAPER = "en_US.UTF-8";
    LC_TELEPHONE = "en_US.UTF-8";
    LC_TIME = "en_US.UTF-8";
  };

  services.xserver.xkb = {
    layout = "us";
    variant = "";
  };

  programs.nix-ld.enable = true;
  programs.gnupg.agent = {
    enable = true;
    enableSSHSupport = true;
  };

  # Bootloader & Secure Boot (Limine + sbctl)
  boot.loader.systemd-boot.enable = lib.mkDefault false;
  boot.loader.limine = {
    enable = lib.mkDefault true;
    maxGenerations = lib.mkDefault 3;
    enrollConfig = lib.mkDefault true;
  };
  boot.loader.efi.canTouchEfiVariables = lib.mkDefault true;
  environment.systemPackages = with pkgs; [
    sbctl
  ];

  virtualisation.docker.enable = true;

  # Tailscale encrypted WireGuard mesh across thinkpad & desktop (zero WAN ports needed on UniFi)
  services.tailscale = {
    enable = true;
    openFirewall = true; # UDP 41641 for direct peer-to-peer LAN & NAT traversal
    useRoutingFeatures = lib.mkDefault "client";
    disableUpstreamLogging = true;
    extraSetFlags = [ "--operator=${user.name}" ];
  };

  system.stateVersion = "26.05";
  networking.hostName = "desktop";

  # Desktop stays online 24/7 so Tailscale and local inference remain reachable
  # even though the shared Noctalia dotfile keeps lock-and-suspend enabled for ThinkPad.
  systemd.targets = {
    sleep.enable = false;
    suspend.enable = false;
    hibernate.enable = false;
    hybrid-sleep.enable = false;
  };

  # Arm Wake-on-LAN (`wol g`) automatically on any wired Ethernet port at boot so Linux drivers
  # don't disarm BIOS Wake-on-LAN on shutdown.
  services.udev.extraRules = ''
    ACTION=="add", SUBSYSTEM=="net", KERNEL=="en*|eth*", RUN+="${pkgs.ethtool}/bin/ethtool -s $name wol g"
  '';

  # Keep Limine Secure Boot signing off until sbctl keys are created & enrolled on Desktop:
  #   1. Reboot into BIOS -> put Secure Boot into "Setup Mode" (clear keys)
  #   2. sudo sbctl create-keys && sudo sbctl enroll-keys --microsoft
  #   3. Set `boot.loader.limine.secureBoot.enable = true;` below and rebuild
  boot.loader.limine.secureBoot.enable = false;

  # Desktop discrete RTX 5090 Blackwell GPU (32GB VRAM + 64GB RAM) — no PRIME offload
  hardware.nvidia = {
    powerManagement.enable = true;
    powerManagement.finegrained = false;
  };

  # Trust Tailscale mesh interface so `http://desktop:8080/v1`, SSH, and remote Moonlight
  # work seamlessly from ThinkPad anywhere in the world (and peer-to-peer over home LAN),
  # while keeping unauthenticated port 8080 closed to non-Tailscale LAN/IoT devices.
  networking.firewall.trustedInterfaces = [ "tailscale0" ];

  # Key-only SSH server (reachable on home UniFi LAN for bootstrap + over Tailscale)
  services.openssh = {
    enable = true;
    settings = {
      PasswordAuthentication = false;
      KbdInteractiveAuthentication = false;
      PermitRootLogin = "no";
      AllowUsers = [ user.name ];
    };
  };

  # Sunshine game/desktop streaming enabled only on Desktop (open on home UniFi LAN + Tailscale)
  services.sunshine = {
    enable = true;
    autoStart = true;
    capSysAdmin = true;
    openFirewall = true;
  };

  # Expose local inference strictly over localhost + Tailscale (`tailscale0` trusted above)
  localInference = {
    enable = true;
    profile = "desktop-32gb-64gb";
    host = "0.0.0.0";
    openFirewall = false;
    idleUnloadSeconds = 1800;
  };

  boot.initrd.availableKernelModules = [ "nvme" "xhci_pci" "ahci" "thunderbolt" "usbhid" "usb_storage" "sd_mod" ];
    boot.initrd.kernelModules = [ ];
    boot.kernelModules = [ "kvm-amd" ];
    boot.extraModulePackages = [ ];

  fileSystems."/" =
    { device = "/dev/disk/by-uuid/0868d2a5-1b21-4e79-a790-597119432366";
      fsType = "ext4";
    };

  fileSystems."/boot" =
    { device = "/dev/disk/by-uuid/8E0B-F952";
      fsType = "vfat";
      options = [ "fmask=0077" "dmask=0077" ];
    };

  swapDevices = [ ];

  nixpkgs.hostPlatform = lib.mkDefault "x86_64-linux";
  hardware.cpu.amd.updateMicrocode = lib.mkDefault config.hardware.enableRedistributableFirmware;
}
