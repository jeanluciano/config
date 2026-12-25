{
  inputs,
  pkgs,
}:
# Only the Nix-managed plugin set lives here. yazi.toml, keymap.toml, and
# init.lua stay as live symlinks in dotfiles/yazi (see modules/home.nix), and
# Yazi inherits Base16 ANSI 16 colors from the terminal.
inputs.wrappers.wrappers.yazi.wrap {
  inherit pkgs;

  # Override the module's default (generatedConfig placeholder) so yazi
  # reads ~/.config/yazi. mkForce beats the module's plain assignment;
  # escapeShellArgWithEnv keeps $HOME expanding at runtime.
  env.YAZI_CONFIG_HOME = pkgs.lib.mkForce "$HOME/.config/yazi";
  escapingFunction = inputs.wrappers.lib.escapeShellArgWithEnv;

  plugins = with pkgs.yaziPlugins; {
    inherit
      toggle-pane
      rich-preview
      full-border
      git
      starship
      ;
  };
}
