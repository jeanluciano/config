---@type vim.lsp.Config
-- Diagnostics-only LSP wrapper for bacon (https://dystroy.org/bacon/).
-- NOT enabled by default: rustaceanvim provides rust-analyzer diagnostics.
-- To use bacon-ls instead, add "bacon_ls" to vim.lsp.enable and set
-- rustaceanvim's checkOnSave/diagnostics.enable to false (see LazyVim rust extra).
return {
  cmd = { 'bacon-ls' },
  filetypes = { 'rust' },
  root_markers = { '.bacon-locations', 'Cargo.toml' },
  init_options = {},
}
