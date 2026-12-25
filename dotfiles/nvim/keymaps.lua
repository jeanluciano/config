-- Colemak note: every movement binding uses arrow keys instead of hjkl, since
-- hjkl sits under a layer on this keyboard.

local map = vim.keymap.set

-- better up/down (LazyVim: j/k act like gj/gk without a count)
map({ "n", "x" }, "j", "v:count == 0 ? 'gj' : 'j'", { desc = "Down", expr = true, silent = true })
map({ "n", "x" }, "<Down>", "v:count == 0 ? 'gj' : 'j'", { desc = "Down", expr = true, silent = true })
map({ "n", "x" }, "k", "v:count == 0 ? 'gk' : 'k'", { desc = "Up", expr = true, silent = true })
map({ "n", "x" }, "<Up>", "v:count == 0 ? 'gk' : 'k'", { desc = "Up", expr = true, silent = true })

-- Move to window using the <ctrl> arrow keys (hjkl is colemak-layered)
map("n", "<C-Left>", "<C-w>h", { desc = "Go to Left Window", remap = true })
map("n", "<C-Down>", "<C-w>j", { desc = "Go to Lower Window", remap = true })
map("n", "<C-Up>", "<C-w>k", { desc = "Go to Upper Window", remap = true })
map("n", "<C-Right>", "<C-w>l", { desc = "Go to Right Window", remap = true })

-- Resize window using <ctrl> shift+arrow keys (plain <C-Up> is Yazi resume)
map("n", "<C-S-Up>", "<cmd>resize +2<cr>", { desc = "Increase Window Height" })
map("n", "<C-S-Down>", "<cmd>resize -2<cr>", { desc = "Decrease Window Height" })
map("n", "<C-S-Left>", "<cmd>vertical resize -2<cr>", { desc = "Decrease Window Width" })
map("n", "<C-S-Right>", "<cmd>vertical resize +2<cr>", { desc = "Increase Window Width" })

-- Move Lines (mini.move is configured with the same <A-arrows> keys)
map("n", "<A-j>", "<cmd>execute 'move .+' . v:count1<cr>==", { desc = "Move Down" })
map("n", "<A-k>", "<cmd>execute 'move .-' . (v:count1 + 1)<cr>==", { desc = "Move Up" })
map("i", "<A-j>", "<esc><cmd>m .+1<cr>==gi", { desc = "Move Down" })
map("i", "<A-k>", "<esc><cmd>m .-2<cr>==gi", { desc = "Move Up" })
map("v", "<A-j>", ":<C-u>execute \"'<,'>move '>+\" . v:count1<cr>gv=gv", { desc = "Move Down" })
map("v", "<A-k>", ":<C-u>execute \"'<,'>move '<-\" . (v:count1 + 1)<cr>gv=gv", { desc = "Move Up" })

-- buffers
map("n", "<S-h>", "<cmd>bprevious<cr>", { desc = "Prev Buffer" })
map("n", "<S-l>", "<cmd>bnext<cr>", { desc = "Next Buffer" })
map("n", "[b", "<cmd>bprevious<cr>", { desc = "Prev Buffer" })
map("n", "]b", "<cmd>bnext<cr>", { desc = "Next Buffer" })
map("n", "<leader>bb", "<cmd>e #<cr>", { desc = "Switch to Other Buffer" })
map("n", "<leader>`", "<cmd>e #<cr>", { desc = "Switch to Other Buffer" })
map("n", "<leader>bd", "<cmd>bdelete<cr>", { desc = "Delete Buffer" })
map("n", "<leader>bD", "<cmd>bdelete<cr>", { desc = "Delete Buffer and Window" })

-- Clear search and stop snippet on escape
map({ "i", "x", "n", "s" }, "<esc>", function()
  vim.cmd("noh")
  return "<esc>"
end, { expr = true, desc = "Escape and Clear hlsearch" })

-- Clear search, diff update and redraw
map(
  "n",
  "<leader>ur",
  "<Cmd>nohlsearch<Bar>diffupdate<Bar>normal! <C-L><CR>",
  { desc = "Redraw / Clear hlsearch / Diff Update" }
)

-- https://github.com/mhinz/vim-galore#saner-behavior-of-n-and-n
map("n", "n", "'Nn'[v:searchforward].'zv'", { expr = true, desc = "Next Search Result" })
map("x", "n", "'Nn'[v:searchforward]", { expr = true, desc = "Next Search Result" })
map("o", "n", "'Nn'[v:searchforward]", { expr = true, desc = "Next Search Result" })
map("n", "N", "'nN'[v:searchforward].'zv'", { expr = true, desc = "Prev Search Result" })
map("x", "N", "'nN'[v:searchforward]", { expr = true, desc = "Prev Search Result" })
map("o", "N", "'nN'[v:searchforward]", { expr = true, desc = "Prev Search Result" })

map("i", ",", ",<c-g>u")
map("i", ".", ".<c-g>u")
map("i", ";", ";<c-g>u")

map({ "i", "x", "n", "s" }, "<C-s>", "<cmd>w<cr><esc>", { desc = "Save File" })

map("n", "<leader>K", "<cmd>norm! K<cr>", { desc = "Keywordprg" })

map("x", "<", "<gv")
map("x", ">", ">gv")

map("n", "gco", "o<esc>Vcx<esc><cmd>normal gcc<cr>fxa<bs>", { desc = "Add Comment Below" })
map("n", "gcO", "O<esc>Vcx<esc><cmd>normal gcc<cr>fxa<bs>", { desc = "Add Comment Above" })

map("n", "<leader>fn", "<cmd>enew<cr>", { desc = "New File" })

map("n", "<leader>xl", function()
  local success, err = pcall(vim.fn.getloclist(0, { winid = 0 }).winid ~= 0 and vim.cmd.lclose or vim.cmd.lopen)
  if not success and err then
    vim.notify(err, vim.log.levels.ERROR)
  end
end, { desc = "Location List" })

map("n", "<leader>xq", function()
  local success, err = pcall(vim.fn.getqflist({ winid = 0 }).winid ~= 0 and vim.cmd.cclose or vim.cmd.copen)
  if not success and err then
    vim.notify(err, vim.log.levels.ERROR)
  end
end, { desc = "Quickfix List" })

map("n", "[q", vim.cmd.cprev, { desc = "Previous Quickfix" })
map("n", "]q", vim.cmd.cnext, { desc = "Next Quickfix" })

map({ "n", "x" }, "<leader>cf", function()
  vim.lsp.buf.format({ async = true })
end, { desc = "Format" })

-- diagnostic
local diagnostic_goto = function(next, severity)
  return function()
    vim.diagnostic.jump({
      count = (next and 1 or -1) * vim.v.count1,
      severity = severity and vim.diagnostic.severity[severity] or nil,
      float = true,
    })
  end
end
map("n", "<leader>cd", vim.diagnostic.open_float, { desc = "Line Diagnostics" })
map("n", "]d", diagnostic_goto(true), { desc = "Next Diagnostic" })
map("n", "[d", diagnostic_goto(false), { desc = "Prev Diagnostic" })
map("n", "]e", diagnostic_goto(true, "ERROR"), { desc = "Next Error" })
map("n", "[e", diagnostic_goto(false, "ERROR"), { desc = "Prev Error" })
map("n", "]w", diagnostic_goto(true, "WARN"), { desc = "Next Warning" })
map("n", "[w", diagnostic_goto(false, "WARN"), { desc = "Prev Warning" })
-- toggle options (built-in vim.o toggles; no Snacks here)
map("n", "<leader>us", function() vim.opt.spell = not vim.opt.spell:get() end, { desc = "Toggle Spelling" })
map("n", "<leader>uw", function() vim.opt.wrap = not vim.opt.wrap:get() end, { desc = "Toggle Wrap" })
map("n", "<leader>uL", function()
  vim.opt.relativenumber = not vim.opt.relativenumber:get()
end, { desc = "Toggle Relative Number" })
map("n", "<leader>ul", function() vim.opt.number = not vim.opt.number:get() end, { desc = "Toggle Line Number" })
map("n", "<leader>ud", function() vim.diagnostic.enable(not vim.diagnostic.is_enabled()) end, { desc = "Toggle Diagnostics" })
map("n", "<leader>uc", function()
  vim.opt.conceallevel = vim.opt.conceallevel:get() > 0 and 0 or 2
end, { desc = "Toggle Conceal Level" })
map("n", "<leader>uA", function()
  vim.opt.showtabline = vim.opt.showtabline:get() > 0 and 0 or 2
end, { desc = "Toggle Tabline" })
map("n", "<leader>uT", function()
  vim.treesitter.stop(0)
  vim.treesitter.start(0)
end, { desc = "Toggle Treesitter" })
map("n", "<leader>ub", function()
  vim.opt.background = vim.opt.background:get() == "light" and "dark" or "light"
end, { desc = "Toggle Dark Background" })
map("n", "<leader>uh", function() vim.lsp.inlay_hint.enable(not vim.lsp.inlay_hint.is_enabled()) end, { desc = "Toggle Inlay Hints" })

-- highlights under cursor
map("n", "<leader>ui", vim.show_pos, { desc = "Inspect Pos" })
map("n", "<leader>uI", function()
  vim.treesitter.inspect_tree()
  vim.api.nvim_input("I")
end, { desc = "Inspect Tree" })

map("n", "<leader>qq", "<cmd>qa<cr>", { desc = "Quit All" })

map("n", "<leader>-", "<C-W>s", { desc = "Split Window Below", remap = true })
map("n", "<leader>|", "<C-W>v", { desc = "Split Window Right", remap = true })
map("n", "<leader>wd", "<C-W>c", { desc = "Delete Window", remap = true })

map("n", "<leader><tab>l", "<cmd>tablast<cr>", { desc = "Last Tab" })
map("n", "<leader><tab>o", "<cmd>tabonly<cr>", { desc = "Close Other Tabs" })
map("n", "<leader><tab>f", "<cmd>tabfirst<cr>", { desc = "First Tab" })
map("n", "<leader><tab><tab>", "<cmd>tabnew<cr>", { desc = "New Tab" })
map("n", "<leader><tab>]", "<cmd>tabnext<cr>", { desc = "Next Tab" })
map("n", "<leader><tab>d", "<cmd>tabclose<cr>", { desc = "Close Tab" })
map("n", "<leader><tab>[", "<cmd>tabprevious<cr>", { desc = "Previous Tab" })

map({ "n", "x" }, "<localleader>r", function() vim.cmd("luafile %") end, { desc = "Run Lua" })

-- ============================================================================
-- Plugin keymaps 
-- ============================================================================

if vim.fn.executable("yazi") == 1 or vim.uv.fs_stat(vim.env.HOME .. "/nvative-yazi/plugin/yazi.lua") then
  map("n", "<leader>e", "<cmd>Yazi quick<CR>", { desc = "Quick explorer" })
  map("n", "<leader>E", "<cmd>Yazi<CR>", { desc = "Open Yazi" })
  map("x", "<leader>E", function()
    require("yazi").open("visual")
  end, { desc = "Open selection in Yazi" })
  map("n", "<leader>cw", "<cmd>Yazi cwd<CR>", { desc = "Yazi in working directory" })
end

local ts_select = require("nvim-treesitter-textobjects.select")
local ts_move = require("nvim-treesitter-textobjects.move")
local ts_repeat = require("nvim-treesitter-textobjects.repeatable_move")

map({ "x", "o" }, "af", function()
  ts_select.select_textobject("@function.outer", "textobjects")
end, { desc = "Around function" })
map({ "x", "o" }, "if", function()
  ts_select.select_textobject("@function.inner", "textobjects")
end, { desc = "Inside function" })
map({ "x", "o" }, "ac", function()
  ts_select.select_textobject("@class.outer", "textobjects")
end, { desc = "Around class" })
map({ "x", "o" }, "ic", function()
  ts_select.select_textobject("@class.inner", "textobjects")
end, { desc = "Inside class" })
map({ "x", "o" }, "aa", function()
  ts_select.select_textobject("@parameter.outer", "textobjects")
end, { desc = "Around parameter" })
map({ "x", "o" }, "ia", function()
  ts_select.select_textobject("@parameter.inner", "textobjects")
end, { desc = "Inside parameter" })

map({ "n", "x", "o" }, "]m", function()
  ts_move.goto_next_start("@function.outer", "textobjects")
end, { desc = "Next function start" })
map({ "n", "x", "o" }, "]M", function()
  ts_move.goto_next_end("@function.outer", "textobjects")
end, { desc = "Next function end" })
map({ "n", "x", "o" }, "[m", function()
  ts_move.goto_previous_start("@function.outer", "textobjects")
end, { desc = "Prev function start" })
map({ "n", "x", "o" }, "[M", function()
  ts_move.goto_previous_end("@function.outer", "textobjects")
end, { desc = "Prev function end" })
map({ "n", "x", "o" }, "]]", function()
  ts_move.goto_next_start("@class.outer", "textobjects")
end, { desc = "Next class start" })
map({ "n", "x", "o" }, "[[", function()
  ts_move.goto_previous_start("@class.outer", "textobjects")
end, { desc = "Prev class start" })

map({ "n", "x", "o" }, ";", ts_repeat.repeat_last_move_next, { desc = "Repeat last move" })
map({ "n", "x", "o" }, ",", ts_repeat.repeat_last_move_previous, { desc = "Repeat last move backward" })

map("n", "<leader>a", "<cmd>AerialToggle!<CR>", { desc = "Aerial outline" })

map("n", "<leader>rn", function()
  return ":IncRename " .. vim.fn.expand("<cword>")
end, { expr = true, desc = "Rename (inc-rename.nvim)" })

map("n", "<leader>qs", function()
  require("persistence").load()
end, { desc = "Restore session" })
map("n", "<leader>qS", function()
  require("persistence").select()
end, { desc = "Choose session" })
map("n", "<leader>ql", function()
  require("persistence").load({ last = true })
end, { desc = "Restore last session" })
map("n", "<leader>qd", function()
  require("persistence").stop()
end, { desc = "Don't save session" })

if package.loaded.lazy then
  local ok, handler = pcall(require, "lazy.core.handler")
  if ok and handler.handlers and not handler.handlers.keys then
    handler.init()
  end
end
require("which-key").setup({
  spec = {
    { "<leader>a", group = "aerial" },
    { "<leader>b", group = "buffers" },
    { "<leader>c", group = "code" },
    { "<leader>f", group = "file/find" },
    { "<leader>q", group = "session/quit" },
    { "<leader>r", group = "rename/refactor" },
    { "<leader>t", group = "tv" },
    { "<leader>u", group = "ui/toggle" },
    { "<leader>w", group = "windows" },
    { "<leader>x", group = "lists" },
    { "<leader><tab>", group = "tabs" },
    { "<localleader>r", group = "run" },
    { "[", group = "prev" },
    { "]", group = "next" },
    { "g", group = "goto" },
    { "gs", group = "surround" },
    { "z", group = "fold" },
  },
})

require("leap").add_default_mappings()

-- Native completion (Super-Tab style) and snippet navigation
map({ "i", "s" }, "<Tab>", function()
  if vim.fn.pumvisible() == 1 then
    local selected = vim.fn.complete_info({ "selected" }).selected
    return selected ~= -1 and "<C-y>" or "<C-n><C-y>"
  elseif vim.snippet.active({ direction = 1 }) then
    return "<Cmd>lua vim.snippet.jump(1)<CR>"
  end
  return "<Tab>"
end, { expr = true, silent = true, desc = "Accept completion or jump snippet forward" })

map({ "i", "s" }, "<S-Tab>", function()
  if vim.fn.pumvisible() == 1 then
    return "<C-p>"
  elseif vim.snippet.active({ direction = -1 }) then
    return "<Cmd>lua vim.snippet.jump(-1)<CR>"
  end
  return "<S-Tab>"
end, { expr = true, silent = true, desc = "Prev completion or jump snippet backward" })

map("i", "<C-Space>", function()
  vim.lsp.completion.get()
end, { desc = "Trigger LSP completion" })

-- Keep <Left>/<Right> moving the cursor in cmdline even when wildmenu pum is open
map("c", "<Left>", function()
  if vim.fn.wildmenumode() == 1 then
    local selected = vim.fn.cmdcomplete_info().selected
    return (selected ~= -1 and "<C-y>" or "<C-e>") .. "<Left>"
  end
  return "<Left>"
end, { expr = true, desc = "Cmdline cursor left" })

map("c", "<Right>", function()
  if vim.fn.wildmenumode() == 1 then
    local selected = vim.fn.cmdcomplete_info().selected
    return (selected ~= -1 and "<C-y>" or "<C-e>") .. "<Right>"
  end
  return "<Right>"
end, { expr = true, desc = "Cmdline cursor right" })

vim.api.nvim_create_autocmd("LspAttach", {
  group = vim.api.nvim_create_augroup("lsp_keymaps", { clear = true }),
  callback = function(args)
    local bufnr = args.buf
    local client = vim.lsp.get_client_by_id(args.data.client_id)
    if not client then
      return
    end
    local map = function(mode, lhs, rhs, desc, opts)
      opts = vim.tbl_extend("force", { buffer = bufnr, desc = desc, silent = true }, opts or {})
      vim.keymap.set(mode, lhs, rhs, opts)
    end
    -- Navigation
    map("n", "gd", vim.lsp.buf.definition, "Goto Definition")
    map("n", "gD", vim.lsp.buf.declaration, "Goto Declaration")
    map("n", "gr", vim.lsp.buf.references, "References")
    map("n", "gI", vim.lsp.buf.implementation, "Goto Implementation")
    map("n", "gy", vim.lsp.buf.type_definition, "Goto Type Definition")
    map("n", "K", function()
      return vim.lsp.buf.hover()
    end, "Hover", { expr = true })
    map("n", "gK", function()
      return vim.lsp.buf.signature_help()
    end, "Signature Help", { expr = true })
    map("i", "<c-k>", function()
      return vim.lsp.buf.signature_help()
    end, "Signature Help", { expr = true })
    -- Actions
    map({ "n", "x" }, "<leader>ca", vim.lsp.buf.code_action, "Code Action")
    map("n", "<leader>cr", vim.lsp.buf.rename, "Rename")
    map("n", "<leader>cl", vim.lsp.buf.hover, "Lsp Info")
    -- Diagnostics
    map("n", "[d", function()
      vim.diagnostic.jump({ count = -vim.v.count1, float = true })
    end, "Prev Diagnostic")
    map("n", "]d", function()
      vim.diagnostic.jump({ count = vim.v.count1, float = true })
    end, "Next Diagnostic")
  end,
})
