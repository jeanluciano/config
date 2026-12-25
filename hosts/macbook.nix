{
  config,
  inputs,
  lib,
  pkgs,
  user,
  ...
}:
let
  atuinDaemonArgs = [
    (lib.getExe pkgs.atuin)
    "daemon"
  ]
  ++ lib.optional (lib.versionAtLeast pkgs.atuin.version "18.13.0") "start";
in
{
  imports = [
    inputs.hjem.darwinModules.default
    ./shared/common.nix
  ];

  nixpkgs.hostPlatform = "aarch64-darwin";

  system = {
    stateVersion = 6;
    primaryUser = user.name;
    configurationRevision = inputs.self.rev or inputs.self.dirtyRev or null;
    defaults = {
      NSGlobalDomain = {
        AppleShowAllExtensions = true;
        "com.apple.sound.beep.volume" = 0.0;
        "com.apple.sound.beep.feedback" = 0;
      };
      dock = {
        autohide = false;
        show-recents = false;
        launchanim = true;
        orientation = "bottom";
        tilesize = 48;
      };
      screencapture.location = "~/Pictures/screenshots";
    };
  };

  users.users.${user.name} = {
    home = "/Users/${user.name}";
    isHidden = false;
    shell = pkgs.zsh;
  };

  nixpkgs.overlays = [ inputs.rust-overlay.overlays.default ];
  environment.systemPackages = with pkgs; [
    (rust-bin.stable.latest.default.override {
      targets = [ "wasm32-wasip1" ];
    })
  ];

  launchd.user.agents = {
    atuin-daemon.serviceConfig = {
      ProgramArguments = atuinDaemonArgs;
      RunAtLoad = true;
      ProcessType = "Background";
      KeepAlive = {
        Crashed = true;
        SuccessfulExit = false;
      };
      EnvironmentVariables = {
        XDG_CONFIG_HOME = config.hjem.users.${user.name}.xdg.config.directory;
      };
    };
  };

  security.pam.services.sudo_local.touchIdAuth = true;
}
