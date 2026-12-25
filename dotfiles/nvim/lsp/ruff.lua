---@type vim.lsp.Config
return {
  cmd = { 'ruff', 'server' },
  filetypes = { 'python' },
  root_dir = function(bufnr, on_dir)
    local name = vim.api.nvim_buf_get_name(bufnr)
    local root = vim.fs.root(bufnr, {
      'pyproject.toml',
      'ruff.toml',
      '.ruff.toml',
      'pyrightconfig.json',
    }) or vim.fs.root(bufnr, '.git')
    local home = vim.fs.normalize(vim.env.HOME or '~')
    if (not root or vim.fs.normalize(root) == home) and name ~= '' then
      root = vim.fs.dirname(name)
    end
    if root and root ~= '' then
      on_dir(root)
    end
  end,
  settings = {},
  -- Disable hover in favor of Pyright (LazyVim convention)
  on_attach = function(client, _)
    client.server_capabilities.hoverProvider = false
  end,
}
