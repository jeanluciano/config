# Nix workstations

NixOS and nix-darwin configs using plain Nix modules, [Hjem](https://github.com/feel-co/hjem), and [nix-wrapper-modules](https://github.com/nix-community/nix-wrapper-modules).

## Layout

- `hosts/` — machine-specific configs (`desktop`, `thinkpad`, `macbook`); `hosts/shared/` holds what they share (common Nix settings, theme, Linux desktop/NVIDIA/inference)
- `modules/` — wrapped applications (`neovim`, `zed`, `yazi`), the Hjem home config (`home.nix`), and Houdini
- `dotfiles/` — live-editable app configs symlinked directly from `~/nix/dotfiles/` via Hjem (edit without rebuilding)

Keep the checkout at `~/nix` so Hjem's out-of-store symlinks resolve.

Zed reads `dotfiles/zed/settings.json` directly, including the macOS provider defaults. Nix supplies the Base16 theme and, on Linux, the inference model list. Before the first switch from the old setup, close Zed and move any existing **regular file** at `~/.config/zed/settings.json` aside. Hjem won't overwrite it. Copy any personal overrides you want to keep into the dotfile.

## Rebuild

```sh
sudo nixos-rebuild switch --flake .#desktop
sudo nixos-rebuild switch --flake .#thinkpad
sudo darwin-rebuild switch --flake .#macbook
```
