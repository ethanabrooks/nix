-- Neovim config, rebuilt one feature at a time. Plugins are installed by nix (common.nix);
-- this file only configures them.

-- Foundation ---------------------------------------------------------------------------------

vim.g.mapleader = " "
vim.g.maplocalleader = "\\"

local opt = vim.opt

-- Line numbers and gutter
opt.number = true
opt.relativenumber = true
opt.signcolumn = "yes" -- always show, so text doesn't shift when diagnostics/git signs appear
opt.cursorline = true

-- Search: case-insensitive unless the pattern has capitals; preview :s replacements in a split
opt.ignorecase = true
opt.smartcase = true
opt.inccommand = "split"

-- Splits open where you'd expect
opt.splitright = true
opt.splitbelow = true

-- Keep context around the cursor
opt.scrolloff = 8
opt.sidescrolloff = 8

-- Wrapped lines break at word boundaries and keep their indent
opt.linebreak = true
opt.breakindent = true

-- Persistent undo across sessions; no swap files
opt.undofile = true
opt.swapfile = false

-- Snappier CursorHold/diagnostics and key-sequence timeout
opt.updatetime = 250
opt.timeoutlen = 400

-- Mouse, system clipboard (over SSH this goes through OSC 52 → tmux → Ghostty)
opt.mouse = "a"
opt.clipboard = "unnamedplus"

-- Show tabs and trailing spaces
opt.list = true
opt.listchars = { tab = "» ", trail = "·", nbsp = "␣" }

-- Indentation comes from filetype plugins and .editorconfig (built in); these are fallbacks
opt.expandtab = true
opt.shiftwidth = 2
opt.tabstop = 2

-- Reload files changed on disk (e.g. by Claude Code) when you come back to them
opt.autoread = true
vim.api.nvim_create_autocmd({ "FocusGained", "BufEnter", "CursorHold" }, {
  group = vim.api.nvim_create_augroup("autoread", { clear = true }),
  command = "silent! checktime",
})

-- Briefly highlight yanked text
vim.api.nvim_create_autocmd("TextYankPost", {
  group = vim.api.nvim_create_augroup("highlight-yank", { clear = true }),
  callback = function()
    vim.hl.on_yank()
  end,
})

-- Esc clears search highlighting
vim.keymap.set("n", "<Esc>", "<cmd>nohlsearch<CR>")

-- Fuzzy finding (fzf-lua) --------------------------------------------------------------------
-- Inside a picker: type to filter, Enter opens, Ctrl-v / Ctrl-s / Ctrl-t open in vsplit / split /
-- tab, Ctrl-q sends results to the quickfix list, F4 toggles the preview.

local fzf = require("fzf-lua")
fzf.setup({
  "default-title",
  files = { cwd_prompt = false }, -- fd: respects .gitignore, includes hidden files
  grep = { hidden = true }, -- ripgrep: respects .gitignore, includes hidden files
  oldfiles = { include_current_session = true },
})
fzf.register_ui_select() -- use fzf-lua for vim.ui.select menus (e.g. code actions later)

local function map(lhs, rhs, desc, mode)
  vim.keymap.set(mode or "n", lhs, rhs, { desc = desc })
end

map("<leader><leader>", fzf.files, "Find files")
map("<leader>/", fzf.live_grep, "Grep project")
map("<leader>*", fzf.grep_cword, "Grep word under cursor")
map("<leader>*", fzf.grep_visual, "Grep selection", "x")
map("<leader>,", fzf.buffers, "Open buffers")
map("<leader>fr", fzf.oldfiles, "Recent files")
map("<leader>fb", fzf.blines, "Lines in this buffer")
map("<leader>fh", fzf.helptags, "Help")
map("<leader>fk", fzf.keymaps, "Keymaps")
map("<leader>f.", fzf.resume, "Resume last search")
