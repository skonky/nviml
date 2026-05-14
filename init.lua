-- nviml: zero-plugin Neovim config
--
-- Dependencies (system tools, not Neovim plugins):
--   fd        - file finder, respects .gitignore       (brew install fd)
--   rg        - ripgrep, fast grep                     (brew install ripgrep)
--   fzf       - fuzzy finder, used in floating term    (brew install fzf)
--   node      - needed for LSP servers
--
-- LSP servers (configured in after/lsp/*.lua):
--   lua_ls, bashls, vtsls, tailwindcss, eslint,
--   jsonls, html, cssls, biome, graphql, marksman, copilot
--
-- Start with: NVIM_APPNAME=nviml nvim
-- Or add to shell: alias nviml='NVIM_APPNAME=nviml nvim'

local augroup = vim.api.nvim_create_augroup("UserConfig", { clear = true })

-- ============================================================================
-- OPTIONS
-- ============================================================================

vim.g.mapleader = " "
vim.g.maplocalleader = " "

-- netrw: flat list, hide dotfiles, no banner
vim.g.netrw_banner = 0
vim.g.netrw_liststyle = 0
vim.cmd([[let g:netrw_list_hide = '\(^\|\s\s\)\zs\.\S\+']])
vim.g.netrw_hide = 1

-- display
vim.opt.number = true
vim.opt.relativenumber = true
vim.opt.cursorline = true
vim.opt.wrap = false
vim.opt.scrolloff = 10
vim.opt.sidescrolloff = 10
vim.opt.signcolumn = "yes"
vim.opt.colorcolumn = "100"
vim.opt.showmatch = true
vim.opt.showmode = false
vim.opt.cmdheight = 1
vim.opt.pumheight = 10
vim.opt.pumblend = 10
vim.opt.winblend = 0
vim.opt.conceallevel = 2
vim.opt.concealcursor = ""
vim.opt.lazyredraw = true
vim.opt.synmaxcol = 300
vim.opt.fillchars = { eob = " " }
vim.opt.guicursor =
"n-v-c:block,i-ci-ve:block,r-cr:hor20,o:hor50,a:blinkwait700-blinkoff400-blinkon250-Cursor/lCursor,sm:block-blinkwait175-blinkoff150-blinkon175"

-- indentation
vim.opt.tabstop = 2
vim.opt.shiftwidth = 2
vim.opt.softtabstop = 2
vim.opt.expandtab = true
vim.opt.smartindent = true
vim.opt.autoindent = true

-- search
vim.opt.ignorecase = true
vim.opt.smartcase = true
vim.opt.hlsearch = true
vim.opt.incsearch = true

-- splits
vim.opt.splitbelow = true
vim.opt.splitright = true

-- folding: treesitter when a parser exists, otherwise indent
vim.opt.foldlevel = 99
vim.opt.foldmethod = "indent"
vim.api.nvim_create_autocmd("FileType", {
  group = augroup,
  callback = function()
    local lang = vim.treesitter.language.get_lang(vim.bo.filetype)
    if lang and pcall(vim.treesitter.language.inspect, lang) then
      vim.wo.foldmethod = "expr"
      vim.wo.foldexpr = "v:lua.vim.treesitter.foldexpr()"
    else
      vim.wo.foldmethod = "indent"
    end
  end,
})

-- completion
vim.opt.completeopt = "menuone,noinsert,noselect"

-- files and backup
vim.opt.backup = false
vim.opt.writebackup = false
vim.opt.swapfile = false
vim.opt.undofile = true
vim.opt.autoread = true
vim.opt.autowrite = false
vim.opt.hidden = true

-- timing
vim.opt.updatetime = 300
vim.opt.timeoutlen = 500
vim.opt.ttimeoutlen = 50

-- misc
vim.opt.termguicolors = true
vim.opt.errorbells = false
vim.opt.backspace = "indent,eol,start"
vim.opt.autochdir = false
vim.opt.iskeyword:append("-")
vim.opt.selection = "inclusive"
vim.opt.mouse = "a"
vim.opt.clipboard:append("unnamedplus")
vim.opt.modifiable = true
vim.opt.encoding = "utf-8"
vim.opt.redrawtime = 10000
vim.opt.maxmempattern = 20000
vim.opt.diffopt:append("linematch:60")

-- wildmenu and :find
vim.opt.path:append("**")
vim.opt.wildmenu = true
vim.opt.wildmode = "longest:full,full"
vim.opt.wildignore:append({
  "*/node_modules/*",
  "*/.git/*",
  "*/dist/*",
  "*/build/*",
  "*/.next/*",
  "*/.nuxt/*",
  "*/out/*",
  "*/coverage/*",
  "*/__pycache__/*",
  "*.pyc",
  "*/venv/*",
  "*/.venv/*",
  "*/target/*",
  "*/vendor/*",
  "*/.turbo/*",
  "*.o",
  "*.obj",
  "*.class",
})

-- filetypes
vim.filetype.add({ extension = { gql = "graphql" } })

-- ============================================================================
-- APPEARANCE
-- ============================================================================

vim.cmd.colorscheme("lunaperche")

-- strip backgrounds so the terminal's own theme shows through
local function set_transparent()
  local groups = {
    "Normal", "NormalNC", "EndOfBuffer", "NormalFloat", "FloatBorder",
    "SignColumn",
    "TabLine", "TabLineFill", "TabLineSel", "ColorColumn",
  }
  for _, g in ipairs(groups) do
    vim.api.nvim_set_hl(0, g, { bg = "none" })
  end
  vim.api.nvim_set_hl(0, "TabLineFill", { bg = "none", fg = "#767676" })

  -- statusline contrast is inverted between light and dark backgrounds
  if vim.o.background == "light" then
    vim.api.nvim_set_hl(0, "StatusLine", { fg = "#ffffff", bg = "#000000" })
    vim.api.nvim_set_hl(0, "StatusLineNC", { fg = "#ffffff", bg = "#000000" })
    vim.api.nvim_set_hl(0, "StatusLineBold", { fg = "#ffffff", bg = "#000000", bold = true })
  else
    vim.api.nvim_set_hl(0, "StatusLine", { fg = "#000000", bg = "#ffffff" })
    vim.api.nvim_set_hl(0, "StatusLineNC", { fg = "#000000", bg = "#ffffff" })
    vim.api.nvim_set_hl(0, "StatusLineBold", { fg = "#000000", bg = "#ffffff", bold = true })
  end
end

set_transparent()
-- re-apply after colorscheme changes so transparency persists
vim.api.nvim_create_autocmd("ColorScheme", { group = augroup, callback = set_transparent })

-- ============================================================================
-- STATUSLINE
-- ============================================================================
-- Active window gets mode + file + branch, inactive gets just file.
-- Branch is cached (5s TTL) to avoid a shell call on every redraw.

local cached_branch = ""
local last_check = 0
local function git_branch()
  local now = vim.loop.now()
  if now - last_check > 5000 then
    cached_branch = vim.fn.system("git branch --show-current 2>/dev/null | tr -d '\n'")
    last_check = now
  end
  if cached_branch ~= "" then
    return " \u{e725} " .. cached_branch .. " "
  end
  return ""
end

local function mode_icon()
  local mode = vim.fn.mode()
  local modes = {
    n = " N",
    i = " I",
    v = " V",
    V = " VL",
    ["\22"] = " VB",
    c = " C",
    s = " S",
    S = " SL",
    ["\19"] = " SB",
    R = " R",
    r = " R",
    ["!"] = " !",
    t = " T",
  }
  return modes[mode] or (" " .. mode)
end

-- exposed globally so %{v:lua...} statusline expressions can call them
_G.mode_icon = mode_icon
_G.git_branch = git_branch

vim.api.nvim_create_autocmd({ "WinEnter", "BufEnter" }, {
  group = augroup,
  callback = function()
    vim.opt_local.statusline = table.concat({
      "  ",
      "%#StatusLineBold#",
      "%{v:lua.mode_icon()}",
      "%#StatusLine#",
      " | %f %h%m%r",
      "%{v:lua.git_branch()}",
      "%=",
    })
  end,
})

vim.api.nvim_create_autocmd({ "WinLeave", "BufLeave" }, {
  group = augroup,
  callback = function()
    vim.opt_local.statusline = "  %f %h%m%r"
  end,
})

-- ============================================================================
-- AUTOCOMMANDS
-- ============================================================================

vim.api.nvim_create_autocmd("TextYankPost", {
  group = augroup,
  callback = function()
    vim.hl.on_yank()
  end,
})

-- restore cursor to last known position when reopening a file
vim.api.nvim_create_autocmd("BufReadPost", {
  group = augroup,
  callback = function()
    if vim.o.diff then
      return
    end
    local last_pos = vim.api.nvim_buf_get_mark(0, '"')
    local last_line = vim.api.nvim_buf_line_count(0)
    local row = last_pos[1]
    if row < 1 or row > last_line then
      return
    end
    pcall(vim.api.nvim_win_set_cursor, 0, last_pos)
  end,
})

-- prose files benefit from soft wrap and spellcheck
vim.api.nvim_create_autocmd("FileType", {
  group = augroup,
  pattern = { "markdown", "text", "gitcommit" },
  callback = function()
    vim.opt_local.wrap = true
    vim.opt_local.linebreak = true
    vim.opt_local.spell = true
  end,
})

-- ============================================================================
-- LSP
-- ============================================================================
-- Server configs live in after/lsp/*.lua (one file per server).
-- Each file returns { cmd, filetypes, root_markers, settings? }.
-- Servers that are project-local (like biome) resolve the binary
-- from node_modules/.bin/ via a custom cmd function.

vim.diagnostic.config({
  virtual_text = { prefix = "●", spacing = 4 },
  signs = {
    text = {
      [vim.diagnostic.severity.ERROR] = " ",
      [vim.diagnostic.severity.WARN] = " ",
      [vim.diagnostic.severity.INFO] = "",
      [vim.diagnostic.severity.HINT] = "",
    },
  },
  underline = true,
  update_in_insert = false,
  severity_sort = true,
  float = {
    border = "rounded",
    source = true,
    header = "",
    prefix = "",
    focusable = false,
    style = "minimal",
  },
})

-- suppress "No code actions available" noise during auto-fix on save
local function silent_code_action(opts)
  local orig = vim.notify
  vim.notify = function(msg, ...)
    if msg ~= "No code actions available" then
      orig(msg, ...)
    end
  end
  vim.lsp.buf.code_action(opts)
  vim.defer_fn(function() vim.notify = orig end, 200)
end

-- auto-fix and format on save via whichever LSP supports it
vim.api.nvim_create_autocmd("BufWritePre", {
  group = augroup,
  callback = function(args)
    local clients = vim.lsp.get_clients({ bufnr = args.buf, method = "textDocument/formatting" })
    if #clients > 0 then
      silent_code_action({ context = { only = { "source.fixAll.biome" } }, apply = true })
      silent_code_action({ context = { only = { "source.fixAll.eslint" } }, apply = true })
      vim.lsp.buf.format({ bufnr = args.buf, timeout_ms = 500 })
    end
  end,
})

vim.api.nvim_create_autocmd("LspAttach", {
  group = augroup,
  callback = function(ev)
    local client = vim.lsp.get_client_by_id(ev.data.client_id)
    if not client then
      return
    end

    local bufnr = ev.buf
    local opts = { noremap = true, silent = true, buffer = bufnr }

    if client:supports_method("textDocument/completion") then
      vim.lsp.completion.enable(true, client.id, bufnr, { autotrigger = true })
    end

    -- navigation
    vim.keymap.set("n", "gd", vim.lsp.buf.definition, opts)
    vim.keymap.set("n", "gD", vim.lsp.buf.declaration, opts)
    vim.keymap.set("n", "gr", vim.lsp.buf.references, opts)
    vim.keymap.set("n", "gi", vim.lsp.buf.implementation, opts)
    vim.keymap.set("n", "gy", vim.lsp.buf.type_definition, opts)
    vim.keymap.set("n", "K", vim.lsp.buf.hover, opts)

    -- actions
    vim.keymap.set("n", "<leader>ca", vim.lsp.buf.code_action, opts)
    vim.keymap.set("n", "<leader>rn", vim.lsp.buf.rename, opts)
    vim.keymap.set("n", "<leader>lf", function()
      silent_code_action({ context = { only = { "source.fixAll.biome" } }, apply = true })
      silent_code_action({ context = { only = { "source.fixAll.eslint" } }, apply = true })
      vim.lsp.buf.format({ bufnr = bufnr })
    end, opts)

    -- diagnostics
    vim.keymap.set("n", "<leader>D", function()
      vim.diagnostic.open_float({ scope = "line" })
    end, opts)
    vim.keymap.set("n", "]d", function()
      vim.diagnostic.jump({ count = 1 })
    end, opts)
    vim.keymap.set("n", "[d", function()
      vim.diagnostic.jump({ count = -1 })
    end, opts)
  end,
})

vim.keymap.set("n", "<leader>q", function()
  vim.diagnostic.setloclist({ open = true })
end, { desc = "Open diagnostic list" })

vim.keymap.set("n", "<leader>Q", vim.diagnostic.setqflist, { desc = "Diagnostics quickfix list" })

vim.lsp.enable({
  "lua_ls",
  "bashls",
  "vtsls",
  "tailwindcss",
  "eslint",
  "jsonls",
  "html",
  "cssls",
  "biome",
  "graphql",
  "marksman",
  "copilot",
})

-- copilot: Tab accepts inline suggestions
vim.lsp.inline_completion.enable()

vim.keymap.set("i", "<Tab>", function()
  if not vim.lsp.inline_completion.get() then
    return "<Tab>"
  end
end, { expr = true, desc = "Accept inline completion" })

-- ============================================================================
-- KEYMAPS: EDITING
-- ============================================================================

-- wrap-aware j/k so visual lines behave naturally without breaking counts
vim.keymap.set("n", "j", function()
  return vim.v.count == 0 and "gj" or "j"
end, { expr = true, silent = true, desc = "Down (wrap-aware)" })
vim.keymap.set("n", "k", function()
  return vim.v.count == 0 and "gk" or "k"
end, { expr = true, silent = true, desc = "Up (wrap-aware)" })

vim.keymap.set("x", "<leader>p", '"_dP', { desc = "Paste without yanking" })
vim.keymap.set({ "n", "v" }, "<leader>x", '"_d', { desc = "Delete without yanking" })
vim.keymap.set("n", "J", "mzJ`z", { desc = "Join lines (keep cursor)" })

vim.keymap.set("n", "<A-j>", ":m .+1<CR>==", { desc = "Move line down" })
vim.keymap.set("n", "<A-k>", ":m .-2<CR>==", { desc = "Move line up" })
vim.keymap.set("v", "<A-j>", ":m '>+1<CR>gv=gv", { desc = "Move selection down" })
vim.keymap.set("v", "<A-k>", ":m '<-2<CR>gv=gv", { desc = "Move selection up" })

-- reselect after indent so you can keep adjusting
vim.keymap.set("v", "<", "<gv", { desc = "Indent left and reselect" })
vim.keymap.set("v", ">", ">gv", { desc = "Indent right and reselect" })

vim.keymap.set("n", "-", "zc", { desc = "Fold" })
vim.keymap.set("n", "+", "zo", { desc = "Unfold" })

-- ============================================================================
-- KEYMAPS: NAVIGATION
-- ============================================================================

vim.keymap.set("n", "<leader>c", ":nohlsearch<CR>", { desc = "Clear search highlights" })

-- keep cursor centered when jumping
vim.keymap.set("n", "n", "nzzzv", { desc = "Next search result (centered)" })
vim.keymap.set("n", "N", "Nzzzv", { desc = "Previous search result (centered)" })
vim.keymap.set("n", "<C-d>", "<C-d>zz", { desc = "Half page down (centered)" })
vim.keymap.set("n", "<C-u>", "<C-u>zz", { desc = "Half page up (centered)" })

vim.keymap.set("n", "<C-h>", "<C-w>h", { desc = "Window left" })
vim.keymap.set("n", "<C-j>", "<C-w>j", { desc = "Window down" })
vim.keymap.set("n", "<C-k>", "<C-w>k", { desc = "Window up" })
vim.keymap.set("n", "<C-l>", "<C-w>l", { desc = "Window right" })

-- ============================================================================
-- KEYMAPS: WINDOWS & BUFFERS
-- ============================================================================

vim.keymap.set("n", "<leader>sv", ":vsplit<CR>", { desc = "Split vertical" })
vim.keymap.set("n", "<leader>sh", ":split<CR>", { desc = "Split horizontal" })
vim.keymap.set("n", "<C-Up>", ":resize +2<CR>", { desc = "Increase height" })
vim.keymap.set("n", "<C-Down>", ":resize -2<CR>", { desc = "Decrease height" })
vim.keymap.set("n", "<C-Left>", ":vertical resize -2<CR>", { desc = "Decrease width" })
vim.keymap.set("n", "<C-Right>", ":vertical resize +2<CR>", { desc = "Increase width" })

vim.keymap.set("n", "<leader>bn", ":bnext<CR>", { desc = "Next buffer" })
vim.keymap.set("n", "<leader>bp", ":bprevious<CR>", { desc = "Previous buffer" })

-- ============================================================================
-- KEYMAPS: TOOLS
-- ============================================================================

vim.keymap.set("n", "<leader>e", function()
  local dir = vim.fn.expand("%:p:h")
  if dir == "" then
    dir = vim.fn.getcwd()
  end
  vim.cmd("edit " .. vim.fn.fnameescape(dir))
end, { desc = "File explorer" })

vim.keymap.set("n", "<leader>pa", function()
  local path = vim.fn.expand("%:p")
  vim.fn.setreg("+", path)
  print("file:", path)
end, { desc = "Copy full file path" })

vim.keymap.set("n", "<leader>td", function()
  vim.diagnostic.enable(not vim.diagnostic.is_enabled())
end, { desc = "Toggle diagnostics" })

-- ============================================================================
-- FZF PICKER
-- ============================================================================
-- All pickers pipe through fzf in a floating terminal. The result is written
-- to a tempfile so the callback runs after the terminal closes. Multi-select
-- (Tab) sends results to the quickfix list instead of opening directly.

local function fzf_pick(fzf_cmd, callback)
  local tmpfile = vim.fn.tempname()
  local cmd = fzf_cmd .. " > " .. tmpfile

  local buf = vim.api.nvim_create_buf(false, true)
  local width = math.floor(vim.o.columns * 0.8)
  local height = math.floor(vim.o.lines * 0.8)
  local win = vim.api.nvim_open_win(buf, true, {
    relative = "editor",
    width = width,
    height = height,
    row = math.floor((vim.o.lines - height) / 2),
    col = math.floor((vim.o.columns - width) / 2),
    style = "minimal",
    border = "rounded",
  })

  vim.fn.termopen(cmd, {
    on_exit = function(_, code)
      if vim.api.nvim_win_is_valid(win) then
        vim.api.nvim_win_close(win, true)
      end
      if code == 0 then
        local lines = vim.fn.readfile(tmpfile)
        vim.fn.delete(tmpfile)
        if #lines > 0 then
          vim.schedule(function()
            callback(lines)
          end)
        end
      else
        vim.fn.delete(tmpfile)
      end
    end,
  })
  vim.cmd("startinsert")
end

local fzf_multi = "--multi --bind 'ctrl-q:select-all+accept'"

vim.keymap.set("n", "<leader>ff", function()
  fzf_pick("fd --type f --hidden --exclude .git | fzf " .. fzf_multi, function(lines)
    if #lines == 1 then
      vim.cmd("edit " .. vim.fn.fnameescape(lines[1]))
    else
      local items = {}
      for _, f in ipairs(lines) do
        table.insert(items, { filename = f, lnum = 1 })
      end
      vim.fn.setqflist({}, " ", { title = "files", items = items })
      vim.cmd("copen")
    end
  end)
end, { desc = "Find file" })

vim.keymap.set("n", "<leader>fg", function()
  fzf_pick("rg --line-number --color=never '' | fzf " .. fzf_multi, function(lines)
    if #lines == 1 then
      local match = lines[1]:match("^(.-):%d+:")
      local lnum = lines[1]:match("^.-:(%d+):")
      if match then
        vim.cmd("edit " .. vim.fn.fnameescape(match))
        if lnum then
          vim.api.nvim_win_set_cursor(0, { tonumber(lnum), 0 })
        end
      end
    else
      vim.fn.setqflist({}, " ", { title = "grep", lines = lines })
      vim.cmd("copen")
    end
  end)
end, { desc = "Grep" })

vim.keymap.set("n", "<leader><leader>", function()
  local bufs = {}
  for _, b in ipairs(vim.api.nvim_list_bufs()) do
    if vim.bo[b].buflisted and vim.api.nvim_buf_get_name(b) ~= "" then
      table.insert(bufs, vim.fn.fnamemodify(vim.api.nvim_buf_get_name(b), ":~:."))
    end
  end
  if #bufs == 0 then
    vim.notify("No buffers open", vim.log.levels.INFO)
    return
  end
  local input = table.concat(bufs, "\n")
  fzf_pick("echo " .. vim.fn.shellescape(input) .. " | fzf", function(lines)
    vim.cmd("edit " .. vim.fn.fnameescape(lines[1]))
  end)
end, { desc = "Switch buffer" })

vim.keymap.set("n", "<leader>fb", ":ls<CR>:b ", { desc = "Switch buffer" })

-- --nth=2.. so fzf ignores the line numbers during fuzzy matching
vim.keymap.set("n", "<leader>/", function()
  local lines = vim.api.nvim_buf_get_lines(0, 0, -1, false)
  local numbered = {}
  for i, line in ipairs(lines) do
    table.insert(numbered, i .. ":" .. line)
  end
  local input = table.concat(numbered, "\n")
  fzf_pick("echo " .. vim.fn.shellescape(input) .. " | fzf --nth=2..", function(result)
    local lnum = tonumber(result[1]:match("^(%d+):"))
    if lnum then
      vim.api.nvim_win_set_cursor(0, { lnum, 0 })
    end
  end)
end, { desc = "Fuzzy search current buffer" })

vim.keymap.set("n", "<leader>gs", function()
  fzf_pick("git diff --name-only HEAD | fzf " .. fzf_multi, function(lines)
    if #lines == 1 then
      vim.cmd("edit " .. vim.fn.fnameescape(lines[1]))
    else
      local items = {}
      for _, f in ipairs(lines) do
        table.insert(items, { filename = f, lnum = 1 })
      end
      vim.fn.setqflist({}, " ", { title = "git changed", items = items })
      vim.cmd("copen")
    end
  end)
end, { desc = "Git changed files" })

-- ============================================================================
-- FLOATING TERMINAL
-- ============================================================================
-- Persistent floating terminal toggled with <leader>t.
-- The buffer survives across toggles so shell state is preserved.

-- clean up terminal buffers that exit successfully
vim.api.nvim_create_autocmd("TermClose", {
  group = augroup,
  callback = function()
    if vim.v.event.status == 0 then
      vim.api.nvim_buf_delete(0, {})
    end
  end,
})

-- terminal buffers don't need line numbers or sign column
vim.api.nvim_create_autocmd("TermOpen", {
  group = augroup,
  callback = function()
    vim.opt_local.number = false
    vim.opt_local.relativenumber = false
    vim.opt_local.signcolumn = "no"
  end,
})

local terminal_state = { buf = nil, win = nil, is_open = false }

local function FloatingTerminal()
  if terminal_state.is_open and terminal_state.win and vim.api.nvim_win_is_valid(terminal_state.win) then
    vim.api.nvim_win_close(terminal_state.win, false)
    terminal_state.is_open = false
    return
  end

  if not terminal_state.buf or not vim.api.nvim_buf_is_valid(terminal_state.buf) then
    terminal_state.buf = vim.api.nvim_create_buf(false, true)
    vim.bo[terminal_state.buf].bufhidden = "hide"
  end

  local width = math.floor(vim.o.columns * 0.8)
  local height = math.floor(vim.o.lines * 0.8)
  local row = math.floor((vim.o.lines - height) / 2)
  local col = math.floor((vim.o.columns - width) / 2)

  terminal_state.win = vim.api.nvim_open_win(terminal_state.buf, true, {
    relative = "editor",
    width = width,
    height = height,
    row = row,
    col = col,
    style = "minimal",
    border = "rounded",
  })

  vim.wo[terminal_state.win].winblend = 0
  vim.wo[terminal_state.win].winhighlight = "Normal:FloatingTermNormal,FloatBorder:FloatingTermBorder"
  vim.api.nvim_set_hl(0, "FloatingTermNormal", { bg = "none" })
  vim.api.nvim_set_hl(0, "FloatingTermBorder", { bg = "none" })

  -- only spawn a shell if the buffer is fresh (no prior terminal content)
  local has_terminal = false
  local lines = vim.api.nvim_buf_get_lines(terminal_state.buf, 0, -1, false)
  for _, line in ipairs(lines) do
    if line ~= "" then
      has_terminal = true
      break
    end
  end
  if not has_terminal then
    vim.fn.termopen(os.getenv("SHELL"))
  end

  terminal_state.is_open = true
  vim.cmd("startinsert")

  -- auto-close the float when focus leaves (e.g. switching buffers)
  vim.api.nvim_create_autocmd("BufLeave", {
    buffer = terminal_state.buf,
    callback = function()
      if terminal_state.is_open and terminal_state.win and vim.api.nvim_win_is_valid(terminal_state.win) then
        vim.api.nvim_win_close(terminal_state.win, false)
        terminal_state.is_open = false
      end
    end,
    once = true,
  })
end

vim.keymap.set("n", "<leader>t", FloatingTerminal, { noremap = true, silent = true, desc = "Toggle floating terminal" })
vim.keymap.set("t", "<Esc>", function()
  if terminal_state.is_open and terminal_state.win and vim.api.nvim_win_is_valid(terminal_state.win) then
    vim.api.nvim_win_close(terminal_state.win, false)
    terminal_state.is_open = false
  end
end, { noremap = true, silent = true, desc = "Close floating terminal" })
