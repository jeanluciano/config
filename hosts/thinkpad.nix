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
    secureBoot.enable = lib.mkDefault true;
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
  networking.hostName = "thinkpad";

  # ThinkPad hybrid Intel + RTX PRO 1000 Blackwell Laptop GPU (8GB VRAM + 96GB RAM)
  hardware.nvidia = {
    powerManagement.enable = true;
    powerManagement.finegrained = true;

    prime = {
      offload = {
        enable = true;
        enableOffloadCmd = true;
      };
      intelBusId = "PCI:0:2:0";
      nvidiaBusId = "PCI:1:0:0";
    };
  };

  # Keep ThinkPad locked down for public Wi-Fi: no Sunshine, zero inbound ports.
  # Access from Desktop uses an encrypted reverse SSH tunnel (`llm tunnel --reverse desktop`).
  localInference = {
    enable = true;
    profile = "thinkpad-8gb-96gb";
    host = "127.0.0.1";
    openFirewall = false;
    idleUnloadSeconds = 600;
  };

  boot.initrd.availableKernelModules = [ "xhci_pci" "thunderbolt" "nvme" "usb_storage" "sd_mod" ];
    boot.initrd.kernelModules = [ ];
    boot.kernelModules = [ "kvm-intel" ];
    boot.extraModulePackages = [ ];

  fileSystems."/" =
    { device = "/dev/disk/by-uuid/99c26db4-047d-440b-8622-0a220a5a9d56";
      fsType = "ext4";
    };

  fileSystems."/boot" =
    { device = "/dev/disk/by-uuid/3AC7-0421";
      fsType = "vfat";
      options = [ "fmask=0077" "dmask=0077" ];
    };

  swapDevices = [ ];

  nixpkgs.hostPlatform = lib.mkDefault "x86_64-linux";
  hardware.cpu.intel.npu.enable = true;
  hardware.cpu.intel.updateMicrocode = lib.mkDefault config.hardware.enableRedistributableFirmware;
}
