vim.opt.number = true -- absolute line numbers
vim.opt.relativenumber = true -- relative line numbers (hybrid with number)
vim.opt.cursorline = true -- highlight the current line
vim.opt.scrolloff = 8 -- lines of context above/below cursor
vim.opt.sidescrolloff = 8 -- columns of context left/right
vim.opt.expandtab = true -- use spaces instead of tabs
vim.opt.shiftwidth = 2 -- size of an indent
vim.opt.tabstop = 2 -- number of spaces tabs count for
vim.opt.softtabstop = 2
vim.opt.ignorecase = true -- case-insensitive search...
vim.opt.smartcase = true -- ...unless capitals are typed
vim.opt.list = true -- show tabs/trailing whitespace
vim.opt.wrap = false -- no line wrapping
vim.opt.mouse = "a" -- mouse support everywhere
vim.opt.laststatus = 3 -- global statusline
vim.opt.timeoutlen = 300 -- faster <leader>/which-key response
vim.opt.updatetime = 200 -- snappier CursorHold/diagnostics
vim.opt.completeopt = "menu,menuone,noselect,fuzzy,popup,preselect" -- completion menu behavior
vim.opt.complete = ".^10,w^5,b^5" -- cap manual <C-n>/<C-p>; skip unloaded buffers & tags
vim.opt.completeitemalign = "kind,abbr,menu" -- icon gutter on the left
vim.opt.pumheight = 10 -- limit completion popup height
vim.opt.pummaxwidth = 50 -- prevent wide signatures from blowing up popup width
vim.opt.pumborder = "rounded" -- match diagnostic float borders
vim.opt.winborder = "rounded" -- rounded borders for hover, signature help, and completion doc popups
vim.opt.wildmode = "noselect:lastused,full" -- cmdline popup without auto-inserting
vim.opt.wildoptions = "pum,fuzzy,tagfile" -- fuzzy popup menu for cmdline completion
vim.opt.showtabline = 2
vim.opt.breakindent = true
vim.opt.foldmethod = "manual"
vim.opt.foldenable = false
vim.opt.swapfile = false
vim.opt.signcolumn = "yes"
vim.opt.smartindent = true
vim.opt.smoothscroll = true
vim.opt.cmdheight = 0
vim.opt.undofile = true
vim.opt.undolevels = 10000
vim.g.mapleader = " "
vim.opt.termguicolors = true


local yazi = vim.env.HOME .. "/nvative-yazi"
if vim.uv.fs_stat(yazi .. "/plugin/yazi.lua") then
  vim.opt.runtimepath:prepend(yazi)
  vim.lsp.config("*", {
    capabilities = {
      workspace = {
        fileOperations = { willRename = true, didRename = true, willDelete = true, didDelete = true },
      },
    },
  })
end

vim.pack.add({
  "https://github.com/BirdeeHub/lze",
  { src = "https://github.com/nvim-treesitter/nvim-treesitter-textobjects", version = "main" },
  "https://github.com/Julian/lean.nvim",
  { src = "https://github.com/mrcjkb/rustaceanvim", version = vim.version.range("^9") },
  "https://github.com/cordx56/rustowl",
  "https://github.com/Saecki/crates.nvim",
  "https://github.com/nvim-treesitter/nvim-treesitter-context",
  "https://github.com/akinsho/bufferline.nvim",
  "https://github.com/nvim-lualine/lualine.nvim",
  "https://github.com/nvim-mini/mini.nvim",
  "https://github.com/folke/ts-comments.nvim",
  "https://github.com/stevearc/aerial.nvim",
  "https://github.com/smjonas/inc-rename.nvim",
  "https://github.com/folke/persistence.nvim",
  "https://github.com/alexpasmantier/tv.nvim",
  "https://github.com/folke/which-key.nvim",
  "https://codeberg.org/andyg/leap.nvim",
})

local ok, nix_theme = pcall(require, "nix_theme")
if not ok then
  nix_theme = {
    lualine = "auto",
    rustowl = {
      definitely_live = "#31748f",
      maybe_initialized = "#9ccfd8",
      imm_borrow = "#c4a7e7",
      mut_borrow = "#c4a7e7",
      move = "#f6c177",
      call = "#ebbcba",
      shared_mut = "#eb6f92",
      outlive = "#eb6f92",
    },
  }
end


local ts_ok, ts = pcall(require, "nvim-treesitter")
if ts_ok then
  ts.setup({})
end

local max_ts_bytes = 1024 * 1024 -- skip Treesitter on files > 1 MB
vim.api.nvim_create_autocmd("FileType", {
  group = vim.api.nvim_create_augroup("treesitter_lazyvim", { clear = true }),
  callback = function(ev)
    if vim.bo[ev.buf].buftype ~= "" then
      return
    end
    local stat = vim.uv.fs_stat(vim.api.nvim_buf_get_name(ev.buf))
    if stat and stat.size > max_ts_bytes then
      return
    end
    local ft = ev.match
    local lang = vim.treesitter.language.get_lang(ft)
    if not lang then
      return
    end
    local ok, _ = pcall(vim.treesitter.query.get, lang, "highlights")
    if not ok then
      return
    end
    pcall(vim.treesitter.start, ev.buf)
    if vim.bo[ev.buf].indentexpr == "" or vim.bo[ev.buf].indentexpr:find("GetLuaIndent") then
      vim.bo[ev.buf].indentexpr = "v:lua.require'nvim-treesitter'.indentexpr()"
    end
  end,
})

vim.g.lean_config = { mappings = true }

vim.g.rustaceanvim = {
  server = {
    on_attach = function(_, bufnr)
      vim.keymap.set("n", "<leader>cR", function()
        vim.cmd.RustLsp("codeAction")
      end, { desc = "Code Action", buffer = bufnr })
      vim.keymap.set("n", "<leader>dr", function()
        vim.cmd.RustLsp("debuggables")
      end, { desc = "Rust Debuggables", buffer = bufnr })
    end,
    default_settings = {
      ["rust-analyzer"] = {
        cargo = {
          allFeatures = true,
          loadOutDirsFromCheck = true,
          buildScripts = { enable = true },
        },
        checkOnSave = true,
        diagnostics = { enable = true },
        procMacro = { enable = true },
        files = {
          exclude = {
            ".direnv",
            ".git",
            ".jj",
            ".github",
            ".gitlab",
            "bin",
            "node_modules",
            "target",
            "venv",
            ".venv",
          },
          watcher = "server",
        },
      },
    },
  },
}

vim.lsp.config("rust-analyzer", {
  capabilities = {
    textDocument = {
      completion = {
        completionItem = {
          resolveSupport = {
            properties = { "additionalTextEdits", "command", "documentation", "detail" },
          },
        },
      },
    },
  },
})

vim.g.rustowl = {
  auto_attach = true,
  auto_enable = false,
  idle_time = 500,
  colors = nix_theme.rustowl,
  client = {
    on_attach = function(_, bufnr)
      vim.keymap.set("n", "<leader>ro", function()
        require("rustowl").toggle(bufnr)
      end, { buffer = bufnr, desc = "Toggle RustOwl" })
    end,
  },
}

require("crates").setup({
  completion = {
    crates = {
      enabled = true,
      max_results = 8,
      min_chars = 3,
    },
  },
  lsp = {
    enabled = true,
    actions = true,
    completion = true,
    hover = true,
  },
})

vim.lsp.enable({
  "lua_ls",
  "pyright",
  "ruff",
  "clangd",
  "nixd",
  "jsonls",
  "taplo",
  "yamlls",
})

vim.diagnostic.config({
  underline = true,
  update_in_insert = false,
  virtual_text = {
    spacing = 4,
    source = "if_many",
    prefix = "●",
  },
  severity_sort = true,
  float = { border = "rounded" },
  signs = {
    text = {
      [vim.diagnostic.severity.ERROR] = " ",
      [vim.diagnostic.severity.WARN] = " ",
      [vim.diagnostic.severity.HINT] = "󰠠 ",
      [vim.diagnostic.severity.INFO] = " ",
    },
  },
})

vim.api.nvim_create_autocmd("LspAttach", {
  group = vim.api.nvim_create_augroup("lsp_inlay_hints", { clear = true }),
  callback = function(args)
    local client = vim.lsp.get_client_by_id(args.data.client_id)
    if not (client and client:supports_method("textDocument/inlayHint")) then
      return
    end
    local bufnr = args.buf
    vim.lsp.inlay_hint.enable(true, { bufnr = bufnr })
    vim.defer_fn(function()
      if vim.api.nvim_buf_is_valid(bufnr) and vim.lsp.inlay_hint.is_enabled({ bufnr = bufnr }) then
        vim.lsp.inlay_hint.enable(false, { bufnr = bufnr })
        vim.lsp.inlay_hint.enable(true, { bufnr = bufnr })
      end
    end, 1000)
  end,
})

local lsp_complete_timer = assert(vim.uv.new_timer())

local function in_ts_comment()
  local ok, node = pcall(vim.treesitter.get_node)
  while ok and node do
    local t = node:type()
    if t:find("comment", 1, true) then
      return true
    end
    node = node:parent()
  end
  return false
end

vim.api.nvim_create_autocmd("LspAttach", {
  group = vim.api.nvim_create_augroup("native_lsp_completion", { clear = true }),
  callback = function(ev)
    local client = vim.lsp.get_client_by_id(ev.data.client_id)
    if not (client and client:supports_method("textDocument/completion")) then
      return
    end
    vim.lsp.completion.enable(true, client.id, ev.buf, {
      autotrigger = true,
      convert = function(item)
        if item.kind == vim.lsp.protocol.CompletionItemKind.Color then
          return {} -- keep Neovim 0.13's built-in colored swatch
        end
        local kind_name = vim.lsp.protocol.CompletionItemKind[item.kind] or "Unknown"
        if _G.MiniIcons then
          local icon, hl = MiniIcons.get("lsp", kind_name)
          return {
            kind = icon,
            kind_hlgroup = hl,
          }
        end
        return {}
      end,
    })

    -- Auto-trigger LSP completion on identifier typing (debounced, LSP-only, skipped in comments)
    local buf_group = vim.api.nvim_create_augroup("native_lsp_completion_auto_" .. ev.buf, { clear = true })
    vim.api.nvim_create_autocmd("InsertCharPre", {
      group = buf_group,
      buffer = ev.buf,
      callback = function()
        lsp_complete_timer:stop()
        if vim.fn.pumvisible() ~= 0 then
          return
        end
        if not vim.v.char:match("[%w_]") then
          return
        end
        lsp_complete_timer:start(
          60,
          0,
          vim.schedule_wrap(function()
            if
              vim.api.nvim_get_current_buf() ~= ev.buf
              or vim.fn.mode() ~= "i"
              or vim.fn.pumvisible() ~= 0
              or in_ts_comment()
            then
              return
            end
            vim.lsp.completion.get()
          end)
        )
      end,
    })
    vim.api.nvim_create_autocmd("InsertLeave", {
      group = buf_group,
      buffer = ev.buf,
      callback = function()
        lsp_complete_timer:stop()
      end,
    })
  end,
})

vim.api.nvim_create_autocmd("CmdlineChanged", {
  group = vim.api.nvim_create_augroup("native_cmdline_completion", { clear = true }),
  pattern = ":",
  callback = function()
    vim.fn.wildtrigger()
  end,
})

vim.opt.termguicolors = true
if nix_theme.base16 then
  local ok_b16, mini_b16 = pcall(require, "mini.base16")
  if ok_b16 then
    mini_b16.setup({ palette = nix_theme.base16 })
  end
end

local function style_pum_matches()
  local pmenu = vim.api.nvim_get_hl(0, { name = "Pmenu", link = false })
  local pmenu_sel = vim.api.nvim_get_hl(0, { name = "PmenuSel", link = false })
  local accent = vim.api.nvim_get_hl(0, { name = "Function", link = false }).fg
  vim.api.nvim_set_hl(0, "PmenuMatch", { fg = accent, bg = pmenu.bg, bold = true })
  vim.api.nvim_set_hl(0, "PmenuMatchSel", { fg = accent, bg = pmenu_sel.bg, bold = true })
end

vim.api.nvim_create_autocmd("ColorScheme", {
  group = vim.api.nvim_create_augroup("pum_match_highlights", { clear = true }),
  callback = style_pum_matches,
})
style_pum_matches()

require("treesitter-context").setup({
  multiwindow = true,
  max_lines = 3,
})

require("bufferline").setup({})

require("lualine").setup({
  options = {
    theme = nix_theme.lualine,
    globalstatus = true,
  },
  winbar = {
    lualine_c = { { "filename", path = 1 } },
  },
  inactive_winbar = {
    lualine_c = { { "filename", path = 1 } },
  },
})

require("aerial").setup({
  attach_mode = "global",
  backends = { "lsp", "treesitter", "markdown", "man" },
  show_guides = true,
  layout = {
    resize_to_content = false,
    win_opts = {
      winhl = "Normal:NormalFloat,FloatBorder:NormalFloat,SignColumn:SignColumnSB",
      signcolumn = "yes",
      statuscolumn = " ",
    },
  },
  guides = {
    mid_item   = "├╴",
    last_item  = "└╴",
    nested_top = "│ ",
    whitespace = "  ",
  },
})


require("mini.icons").setup()
require("mini.ai").setup()
require("mini.indentscope").setup()
require("mini.animate").setup()
require("mini.diff").setup()
require("mini.move").setup({
  mappings = {
    left = "<A-Left>",
    right = "<A-Right>",
    down = "<A-Down>",
    up = "<A-Up>",
    line_left = "",
    line_right = "",
    line_down = "",
    line_up = "",
  },
})
require("mini.comment").setup()
require("ts-comments").setup()
require("inc_rename").setup({})
require("nvim-treesitter-textobjects").setup({
  select = { lookahead = true },
  move = { set_jumps = true },
})
dofile(vim.fn.stdpath("config") .. "/keymaps.lua")
require("lze").load({})
