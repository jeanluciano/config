{
  config,
  lib,
  pkgs,
  user,
  ...
}:
let
  houdiniRaw = pkgs.houdini.override {
    unwrapped = pkgs.callPackage "${pkgs.path}/pkgs/by-name/ho/houdini/runtime-build.nix" rec {
      version = "22.0.508";
      eulaDate = "2021-10-13";
      src = pkgs.requireFile {
        name = "houdini-${version}-linux_x86_64_gcc14.2.tar.gz";
        hash = "sha256-Rf+66RHd3sMAqxd4z34TGBZUaNrka/lBGg9Wwxo9ZHM=";
        url = "https://www.sidefx.com/download/daily-builds/?show_launcher=false&production=true&linux=true";
      };
      outputHash = "sha256-ZV/62LwesxC4I5ZbPZhg5sEfLqLJAH0b4LOex6otWuA=";
    };
  };

  # Wrap Houdini binaries so:
  # - NixOS's global Qt5/Qt6 plugin & QML paths don't collide with Houdini 22's bundled Qt6/PySide6
  # - SHFS points to a user-writable directory instead of /opt/sidefx/shfs
  # - StartupWindow splash race on tiling WMs is bypassed by default
  houdini = pkgs.symlinkJoin {
    name = "houdini-${houdiniRaw.version}";
    paths = [ houdiniRaw ];
    nativeBuildInputs = [ pkgs.makeWrapper ];
    postBuild = ''
      for bin in houdini houdinicore houdinifx hkey hython husk mantra hotl hgpuinfo; do
        if [ -e "$out/bin/$bin" ]; then
          rm "$out/bin/$bin"
          makeWrapper "${houdiniRaw}/bin/$bin" "$out/bin/$bin" \
            --unset QT_PLUGIN_PATH \
            --unset QML2_IMPORT_PATH \
            --unset QT_QPA_PLATFORMTHEME \
            --unset QTWEBKIT_PLUGIN_PATH \
            --set QT_QPA_PLATFORM xcb \
            --set-default HOUDINI_NO_START_PAGE_SPLASH 1 \
            --run 'export SHFS="''${SHFS:-$HOME/.local/share/sidefx/shfs}"; mkdir -p "$SHFS"' \
            --run 'export HOUDINI_USER_PREF_DIR="''${HOUDINI_USER_PREF_DIR:-$HOME/.config/houdini__HVER__}"'
        fi
      done
    '';
    passthru = {
      inherit (houdiniRaw) unwrapped version;
    };
  };

  houdiniShfsRepair = pkgs.writeShellScriptBin "houdini-shfs-repair" ''
    exec "${houdini}/bin/hython" "${houdini.unwrapped}/houdini/python3.13libs/shfs_repair.py" "$@"
  '';

  houdiniDesktop = pkgs.makeDesktopItem {
    name = "houdini";
    desktopName = "Houdini ${houdini.version}";
    comment = "SideFX Houdini 3D Animation & VFX";
    exec = "${lib.optionalString config.hardware.nvidia.prime.offload.enableOffloadCmd "nvidia-offload "}${houdini}/bin/houdini %f";
    icon = "${houdini.unwrapped}/houdini/cloudsubmit/houdini_icon.png";
    categories = [
      "Graphics"
      "3DGraphics"
    ];
    mimeTypes = [
      "application/x-houdini"
    ];
  };

  hkeyDesktop = pkgs.makeDesktopItem {
    name = "houdini-hkey";
    desktopName = "Houdini License Administrator";
    comment = "Manage SideFX Houdini licenses";
    exec = "${houdini}/bin/hkey";
    icon = "${houdini.unwrapped}/houdini/cloudsubmit/houdini_icon.png";
    categories = [
      "Graphics"
      "Settings"
    ];
  };
in
{
  environment.systemPackages = [
    houdini
    houdiniShfsRepair
    houdiniDesktop
    hkeyDesktop
  ];

  hjem.users.${user.name} = { config, ... }: {
    xdg.config.files."houdini22.0".source = "${config.directory}/nix/dotfiles/houdini22.0";
  };
}
