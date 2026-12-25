---@type vim.lsp.Config
return {
  cmd = { 'pyright-langserver', '--stdio' },
  filetypes = { 'python' },
  root_dir = function(bufnr, on_dir)
    local name = vim.api.nvim_buf_get_name(bufnr)
    local root = vim.fs.root(bufnr, {
      'pyrightconfig.json',
      'pyproject.toml',
      'setup.py',
      'setup.cfg',
      'requirements.txt',
      'Pipfile',
      'ruff.toml',
      '.ruff.toml',
    }) or vim.fs.root(bufnr, '.git')
    local home = vim.fs.normalize(vim.env.HOME or '~')
    if (not root or vim.fs.normalize(root) == home) and name ~= '' then
      root = vim.fs.dirname(name)
    end
    if root and root ~= '' then
      on_dir(root)
    end
  end,
  settings = {
    pyright = {
      disableTaggedHints = true,
    },
    python = {
      analysis = {
        autoSearchPaths = true,
        useLibraryCodeForTypes = true,
        diagnosticMode = 'openFilesOnly',
      },
    },
  },
}
