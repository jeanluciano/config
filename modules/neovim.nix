{
  inputs,
  pkgs,
  theme,
}:
let
  inherit (pkgs) lib;
  colors = theme.colors;

  lualine = {
    normal = {
      a = { fg = colors.base00; bg = colors.base0D; gui = "bold"; };
      b = { fg = colors.base0D; bg = colors.base02; };
      c = { fg = colors.base05; bg = colors.base01; };
    };
    insert = {
      a = { fg = colors.base00; bg = colors.base0B; gui = "bold"; };
      b = { fg = colors.base0B; bg = colors.base02; };
      c = { fg = colors.base05; bg = colors.base01; };
    };
    visual = {
      a = { fg = colors.base00; bg = colors.base0E; gui = "bold"; };
      b = { fg = colors.base0E; bg = colors.base02; };
      c = { fg = colors.base05; bg = colors.base01; };
    };
    replace = {
      a = { fg = colors.base00; bg = colors.base08; gui = "bold"; };
      b = { fg = colors.base08; bg = colors.base02; };
      c = { fg = colors.base05; bg = colors.base01; };
    };
    command = {
      a = { fg = colors.base00; bg = colors.base09; gui = "bold"; };
      b = { fg = colors.base09; bg = colors.base02; };
      c = { fg = colors.base05; bg = colors.base01; };
    };
    terminal = {
      a = { fg = colors.base00; bg = colors.base0C; gui = "bold"; };
      b = { fg = colors.base0C; bg = colors.base02; };
      c = { fg = colors.base05; bg = colors.base01; };
    };
    inactive = {
      a = { fg = colors.base03; bg = colors.base01; gui = "bold"; };
      b = { fg = colors.base03; bg = colors.base01; };
      c = { fg = colors.base03; bg = colors.base01; };
    };
  };

  nixTheme = {
    inherit lualine;
    base16 = colors;
    rustowl = {
      definitely_live = colors.base0B;
      maybe_initialized = colors.base0C;
      imm_borrow = colors.base0D;
      mut_borrow = colors.base0E;
      move = colors.base09;
      call = colors.base0A;
      shared_mut = colors.base08;
      outlive = colors.base08;
    };
  };

  nixThemePlugin = pkgs.vimUtils.buildVimPlugin {
    pname = "nix-theme";
    version = "1.0";
    src = pkgs.writeTextDir "lua/nix_theme.lua" (
      "return " + (lib.generators.toLua { } nixTheme) + ";\n"
    );
  };
in
inputs.wrappers.wrappers.neovim.wrap {
  inherit pkgs;
  package = inputs.neovim-pkgs.legacyPackages.${pkgs.stdenv.hostPlatform.system}.neovim-unwrapped;
  settings.aliases = [
    "vi"
    "vim"
  ];
  specs.nix-theme = {
    data = nixThemePlugin;
  };
  specs.base16 = {
    data = pkgs.vimPlugins.mini-base16;
    before = [ "INIT_MAIN" ];
    info = colors;
    config = ''
      local info = ...
      require("mini.base16").setup({ palette = info })
    '';
  };
  runtimePkgs = with pkgs; [
    # rust-analyzer shells out to `python3` for build scripts of crates
    # like pyo3 (FetchBuildDataError otherwise, breaking go-to-definition).
    python3
    pyright
    ruff
    nixfmt
    rustfmt
    clang-tools
    rust-analyzer
    inputs.rustowl-flake.packages.${pkgs.stdenv.hostPlatform.system}.rustowl
    cargo
    rustc
    clippy
    nixd
    markdownlint-cli2
    gnumake
    tree-sitter
    lua-language-server
    vscode-langservers-extracted
    taplo
    yaml-language-server
    lean4
    (if stdenv.hostPlatform.isDarwin then stdenv.cc else gcc)
  ];
  # Tree-sitter parsers + queries, prebuilt by nix and collated into a
  # single runtimepath entry (collateGrammars = true by default). This
  # removes the need for nvim-treesitter to download/compile anything at
  # runtime; the Lua config only calls setup() and uses indentexpr.
  specs.treesitter = {
    data = with pkgs.vimPlugins; [
      (nvim-treesitter.withPlugins (
        p: with p; [
          bash
          c
          cpp
          css
          diff
          html
          javascript
          jsdoc
          json
          lua
          luadoc
          luap
          markdown
          markdown_inline
          nix
          printf
          python
          query
          regex
          ron
          rust
          toml
          tsx
          typescript
          vim
          vimdoc
          xml
          yaml
        ]
      ))
    ];
  };
}
