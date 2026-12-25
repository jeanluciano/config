# Central Base16 theme (Stylix-style, backed by `pkgs.base16-schemes`).
#
# Pick any scheme slug from `${pkgs.base16-schemes}/share/themes/<slug>.yaml`, e.g.:
#   "rose-pine", "rose-pine-moon", "rose-pine-dawn",
#   "catppuccin-mocha", "catppuccin-macchiato", "catppuccin-frappe", "catppuccin-latte",
#   "kanagawa", "gruvbox-dark-medium", "tokyo-night-dark"
{ pkgs }:
let
  themeConfig = {
    scheme = "rose-pine";
    # polarity = "dark";
    # palette = { base00 = "191724"; };
  };

  inherit (pkgs) lib;

  base16Keys = [
    "base00"
    "base01"
    "base02"
    "base03"
    "base04"
    "base05"
    "base06"
    "base07"
    "base08"
    "base09"
    "base0A"
    "base0B"
    "base0C"
    "base0D"
    "base0E"
    "base0F"
  ];

  scheme = themeConfig.scheme or null;
  overrides = themeConfig.palette or { };

  parseSchemeYaml =
    path:
    let
      lines = lib.splitString "\n" (builtins.readFile path);
      matchField =
        key:
        let
          hits = lib.concatMap (
            line:
            let
              m = builtins.match "^[[:space:]]*${key}:[[:space:]]*\"?([^\"#]*)\"?[[:space:]]*$" line;
            in
            if m == null then [ ] else [ (lib.trim (builtins.head m)) ]
          ) lines;
        in
        if hits == [ ] then null else builtins.head hits;
      matchColor =
        key:
        let
          hits = lib.concatMap (
            line:
            let
              m = builtins.match "^[[:space:]]*${key}:[[:space:]]*\"?#?([0-9a-fA-F]{6})\"?.*$" line;
            in
            if m == null then [ ] else [ (lib.toLower (builtins.head m)) ]
          ) lines;
        in
        if hits == [ ] then
          throw "Base16 scheme ${toString path} is missing color '${key}'"
        else
          builtins.head hits;
    in
    {
      name = matchField "name";
      variant = matchField "variant";
      palette = lib.genAttrs base16Keys matchColor;
    };

  loaded =
    if scheme == null then
      {
        name = "Custom";
        variant = "dark";
        palette = { };
      }
    else
      let
        path = "${pkgs.base16-schemes}/share/themes/${scheme}.yaml";
      in
      assert lib.assertMsg (builtins.pathExists path)
        "Unknown Base16 scheme '${scheme}' (not found in ${pkgs.base16-schemes}/share/themes)";
      parseSchemeYaml path;

  stripHash = value: if builtins.isString value then lib.removePrefix "#" value else value;
  rawPalette = loaded.palette // (lib.mapAttrs (_: stripHash) overrides);

  extraKeys = lib.subtractLists base16Keys (builtins.attrNames overrides);
  missingKeys = lib.subtractLists (builtins.attrNames rawPalette) base16Keys;
  validHex = v: builtins.isString v && builtins.match "^[0-9a-fA-F]{6}$" v != null;

  checks =
    [ (lib.assertMsg (builtins.isAttrs overrides) "theme.palette must be an attrset") ]
    ++ map (k: lib.assertMsg false "theme.palette contains unsupported key '${k}'") extraKeys
    ++ map (k: lib.assertMsg false "theme.palette is missing required key '${k}'") missingKeys
    ++ map (
      k:
      lib.assertMsg (validHex (rawPalette.${k} or null))
        "theme.palette.${k} must be a 6-digit hex color"
    ) base16Keys;

  validated = builtins.foldl' (acc: c: builtins.seq c acc) true checks;

  palette = builtins.seq validated (lib.mapAttrs (_: lib.toLower) rawPalette);
  c = lib.mapAttrs (_: v: "#${v}") palette;
  polarity = themeConfig.polarity or (if loaded.variant == "light" then "light" else "dark");
  name = themeConfig.name or (loaded.name or "Base16");

  rgb =
    hex:
    builtins.concatStringsSep " " (
      map (offset: toString (lib.fromHexString (builtins.substring offset 2 hex))) [
        0
        2
        4
      ]
    );

  noctaliaMode = {
    primary = c.base0D;
    on_primary = c.base00;
    secondary = c.base0B;
    on_secondary = c.base00;
    tertiary = c.base0C;
    on_tertiary = c.base00;
    error = c.base08;
    on_error = c.base00;
    surface = c.base00;
    on_surface = c.base05;
    surface_container = c.base01;
    on_surface_variant = c.base04;
    outline_variant = c.base07;
    hover = c.base02;
    on_hover = c.base05;
    terminal = {
      background = c.base00;
      foreground = c.base05;
      cursor = c.base0D;
      cursor_text = c.base00;
      selection_bg = c.base02;
      selection_fg = c.base05;
      normal = {
        black = c.base00;
        red = c.base08;
        green = c.base0B;
        yellow = c.base09;
        blue = c.base0D;
        magenta = c.base0E;
        cyan = c.base0C;
        white = c.base05;
      };
      bright = {
        black = c.base03;
        red = c.base08;
        green = c.base0B;
        yellow = c.base0A;
        blue = c.base0D;
        magenta = c.base0E;
        cyan = c.base0C;
        white = c.base06;
      };
    };
  };

  umbrielText =
    lib.replaceStrings
      [ "#89B4FAFF" "#585B70FF" "#F38BA8FF" "#1E1E2EFF" "#11111BFF" ]
      [ "${c.base0D}FF" "${c.base03}FF" "${c.base08}FF" "${c.base00}FF" "${c.base00}FF" ]
      (builtins.readFile ../../dotfiles/umbriel/config.toml);

  # Only theme targets that cannot inherit ANSI 16 colors from the terminal.
  # TUI apps (yazi, k9s, lazygit, starship, atuin, zsh) inherit Zellij's
  # `terminal_colors` automatically; Neovim uses mini.base16; Zed uses its `base16` extension.
  files = {
    zellij = pkgs.writeText "zellij-current.kdl" ''
      themes {
        current {
          bg "${c.base01}"
          fg "${c.base05}"
          black "${c.base00}"
          red "${c.base08}"
          green "${c.base0B}"
          yellow "${c.base0A}"
          blue "${c.base0D}"
          magenta "${c.base0E}"
          cyan "${c.base0C}"
          white "${c.base05}"
          orange "${c.base09}"
          terminal_colors {
            black ${rgb palette.base00}
            red ${rgb palette.base08}
            green ${rgb palette.base0B}
            yellow ${rgb palette.base0A}
            blue ${rgb palette.base0D}
            magenta ${rgb palette.base0E}
            cyan ${rgb palette.base0C}
            white ${rgb palette.base05}
            bright_black ${rgb palette.base03}
            bright_red ${rgb palette.base08}
            bright_green ${rgb palette.base0B}
            bright_yellow ${rgb palette.base09}
            bright_blue ${rgb palette.base0D}
            bright_magenta ${rgb palette.base0E}
            bright_cyan ${rgb palette.base0C}
            bright_white ${rgb palette.base06}
          }
        }
      }
    '';

    umbriel = pkgs.writeText "umbriel-config.toml" umbrielText;

    noctalia = pkgs.writeText "noctalia-current.json" (
      builtins.toJSON {
        version = 2;
        base = name;
        dark = noctaliaMode;
        light = noctaliaMode;
      }
      + "\n"
    );

    gtkCss = pkgs.writeText "gtk-base16.css" ''
      @define-color accent_color ${c.base0D};
      @define-color accent_bg_color ${c.base0D};
      @define-color accent_fg_color ${c.base00};
      @define-color destructive_color ${c.base08};
      @define-color destructive_bg_color ${c.base08};
      @define-color destructive_fg_color ${c.base00};
      @define-color success_color ${c.base0B};
      @define-color warning_color ${c.base09};
      @define-color error_color ${c.base08};
      @define-color window_bg_color ${c.base00};
      @define-color window_fg_color ${c.base05};
      @define-color view_bg_color ${c.base00};
      @define-color view_fg_color ${c.base05};
      @define-color headerbar_bg_color ${c.base01};
      @define-color headerbar_fg_color ${c.base05};
      @define-color headerbar_border_color ${c.base02};
      @define-color card_bg_color ${c.base01};
      @define-color card_fg_color ${c.base05};
      @define-color dialog_bg_color ${c.base01};
      @define-color dialog_fg_color ${c.base05};
      @define-color popover_bg_color ${c.base01};
      @define-color popover_fg_color ${c.base05};
      @define-color sidebar_bg_color ${c.base01};
      @define-color sidebar_fg_color ${c.base05};
      @define-color secondary_sidebar_bg_color ${c.base01};
      @define-color secondary_sidebar_fg_color ${c.base05};
      @define-color shade_color rgba(0, 0, 0, 0.25);
    '';
  };
in
{
  inherit scheme name polarity palette files;
  colors = c;
}
