{
  inputs,
  lib,
  pkgs,
  theme,
  user,
  ...
}:
let
  system = pkgs.stdenv.hostPlatform.system;
  luciole = inputs.luciole.packages.${system}.default;

  isRosePineScheme = builtins.elem theme.scheme [
    "rose-pine"
    "rose-pine-moon"
    "rose-pine-dawn"
  ];
  gtkIconTheme =
    if isRosePineScheme then
      theme.scheme
    else if theme.polarity == "light" then
      "Papirus-Light"
    else
      "Papirus-Dark";
  gtkThemeName = if theme.polarity == "light" then "adw-gtk3" else "adw-gtk3-dark";
in
{
  # Audio, printing, keyboard & shell plumbing
  services.printing.enable = true;

  services.pulseaudio.enable = false;
  security.rtkit.enable = true;
  services.pipewire = {
    enable = true;
    alsa.enable = true;
    alsa.support32Bit = true;
    pulse.enable = true;
  };

  programs.zsh.enable = true;
  programs.bazecor.enable = true;
  programs.dconf.enable = true;
  programs.firefox.enable = true;
  hardware.uinput.enable = true;

  # Wayland portals & desktop hardware plumbing
  xdg.portal = {
    enable = true;
    extraPortals = [
      luciole
      pkgs.xdg-desktop-portal-gtk
    ];
    config.umbriel."org.freedesktop.impl.portal.FileChooser" = lib.mkForce [
      "luciole"
      "gtk"
    ];
  };

  hardware.bluetooth.enable = true;
  services.power-profiles-daemon.enable = true;
  services.upower.enable = true;
  services.gnome.gnome-keyring.enable = true;
  services.gvfs.enable = true;
  services.udisks2.enable = true;
  security.polkit.enable = true;

  environment.sessionVariables = {
    NIXOS_OZONE_WL = "1";
    MOZ_ENABLE_WAYLAND = "1";
  };

  environment.systemPackages = with pkgs; [
    luciole
    xwayland-satellite
    wl-clipboard
    brightnessctl
    playerctl
    inputs.llm-agents.packages.${system}.antigravity-hub
    antigravity-ide
  ];

  programs.umbriel.enable = true;

  # Display manager & shell: Noctalia Greeter (greetd) + Noctalia v5
  services.displayManager = {
    defaultSession = "umbriel";
    noctalia-greeter = {
      enable = true;
      passwordlessSyncUsers = [ user.name ];
      settings = {
        session.default = "Umbriel";
        user.default = user.name;
        keyboard.layout = "us";
        # Disable greeter idle handling so only Noctalia manages idle/DPMS
        idle.timeout = 0;
      };
    };
  };
  programs.noctalia = {
    enable = true;
    recommendedServices.enable = true;
  };
  security.pam.services.greetd.enableGnomeKeyring = true;

  # Workstation user packages, live compositor/shell dotfiles, GTK & user services
  hjem.users.${user.name} =
    {
      config,
      osConfig,
      pkgs,
      ...
    }:
    let
      dotfiles = "${config.directory}/nix/dotfiles";
      noctalia = lib.getExe osConfig.programs.noctalia.package;
      dconf = "${pkgs.dconf}/bin/dconf";
      gtkSettings = ''
        [Settings]
        gtk-decoration-layout=:maximize,close
        gtk-icon-theme-name=${gtkIconTheme}
        gtk-theme-name=${gtkThemeName}
        gtk-application-prefer-dark-theme=${if theme.polarity == "dark" then "1" else "0"}
      '';
    in
    {
      packages =
        (with pkgs; [
          obsidian
          bitwarden-desktop
          adw-gtk3
          inputs.sidra.packages.${system}.default
        ])
        ++ [ (if isRosePineScheme then pkgs.rose-pine-icon-theme else pkgs.papirus-icon-theme) ];

      xdg.config.files = {
        "umbriel/config.toml".source = theme.files.umbriel;
        "noctalia/config.toml".source = "${dotfiles}/noctalia/config.toml";
        "noctalia/palettes/Current.json".source = theme.files.noctalia;
        "gtk-3.0/settings.ini".text = gtkSettings;
        "gtk-4.0/settings.ini".text = gtkSettings;
        "gtk-3.0/gtk.css".source = theme.files.gtkCss;
        "gtk-4.0/gtk.css".source = theme.files.gtkCss;
      };

      files.".gtkrc-2.0".text = ''
        gtk-icon-theme-name="${gtkIconTheme}"
        gtk-theme-name="${gtkThemeName}"
      '';
      environment.sessionVariables = {
        GTK2_RC_FILES = "${config.directory}/.gtkrc-2.0";
        GTK_THEME = gtkThemeName;
      };

      systemd.services = {
        noctalia = {
          description = "Noctalia - A lightweight Wayland shell and bar";
          documentation = [ "https://docs.noctalia.dev/v5/" ];
          partOf = [ "graphical-session.target" ];
          after = [ "graphical-session.target" ];
          wantedBy = [ "graphical-session.target" ];
          # Resolve desktop entry commands from both system and user profiles.
          enableDefaultPath = false;
          serviceConfig = {
            ExecStart = noctalia;
            Restart = "on-failure";
          };
        };

        # Show maximize and close buttons (without minimize) in Firefox, Thunderbird, and GTK apps.
        desktop-preferences = {
          description = "Apply desktop button layout, GTK theme, and icon theme";
          wantedBy = [ "graphical-session.target" ];
          serviceConfig = {
            Type = "oneshot";
            ExecStart = [
              ''${dconf} write /org/gnome/desktop/wm/preferences/button-layout "':maximize,close'"''
              ''${dconf} write /org/gnome/desktop/interface/icon-theme "'${gtkIconTheme}'"''
              ''${dconf} write /org/gnome/desktop/interface/gtk-theme "'${gtkThemeName}'"''
              ''${dconf} write /org/gnome/desktop/interface/color-scheme "'prefer-${theme.polarity}'"''
            ];
          };
        };
      };
    };
}
