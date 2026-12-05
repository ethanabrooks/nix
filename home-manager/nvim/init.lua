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

-- Indent with two spaces everywhere (Tab inserts them, >> shifts by them). A project's
-- .editorconfig still overrides this. Python and Rust ship a "recommended style" of four spaces;
-- turn that off so they follow these settings too.
opt.expandtab = true
opt.shiftwidth = 2
opt.tabstop = 2
opt.softtabstop = -1 -- Tab / Backspace move by shiftwidth
vim.g.python_recommended_style = 0
vim.g.rust_recommended_style = 0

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

-- Look ---------------------------------------------------------------------------------------
-- Catppuccin: latte when the terminal is light, mocha when dark (Neovim asks the terminal for its
-- background colour at startup). Tree-sitter parsers (installed by nix) do the highlighting.

require("catppuccin").setup({
  flavour = "auto",
  background = { light = "latte", dark = "mocha" },
  integrations = { fzf = true, which_key = true },
})
vim.cmd.colorscheme("catppuccin")

require("nvim-treesitter.configs").setup({
  highlight = { enable = true },
})

-- Lazy loading -------------------------------------------------------------------------------
-- Returns a function that requires `module` and runs `setup` on it the first time it's called.
-- With `command_prefix`, typing a matching : command (e.g. :FzfLua) loads it first too.
local function lazy(module, setup, command_prefix)
  local loaded
  local function get()
    if not loaded then
      loaded = require(module)
      setup(loaded)
    end
    return loaded
  end
  if command_prefix then
    vim.api.nvim_create_autocmd("CmdlineLeave", {
      group = vim.api.nvim_create_augroup("lazy-" .. module, { clear = true }),
      callback = function()
        if vim.v.event.cmdtype == ":" and vim.fn.getcmdline():match("^%s*" .. command_prefix) then
          get()
        end
      end,
    })
  end
  return get
end

local function map(lhs, rhs, desc, mode)
  vim.keymap.set(mode or "n", lhs, rhs, { desc = desc })
end

-- Fuzzy finding (fzf-lua) --------------------------------------------------------------------
-- Inside a picker: type to filter, Enter opens, Ctrl-v / Ctrl-s / Ctrl-t open in vsplit / split /
-- tab, Ctrl-q sends results to the quickfix list, F4 toggles the preview.
-- Loaded on first use (~10 ms saved at startup).

local get_fzf = lazy("fzf-lua", function(fzf_lua)
  fzf_lua.setup({
    "default-title",
    files = { cwd_prompt = false }, -- fd: respects .gitignore, includes hidden files
    grep = { hidden = true }, -- ripgrep: respects .gitignore, includes hidden files
    oldfiles = { include_current_session = true },
  })
  fzf_lua.register_ui_select() -- vim.ui.select menus (e.g. code actions) open in fzf-lua
end, "FzfLua")

-- fzf.files, fzf.lsp_references, ...: each loads fzf-lua on first call
local fzf = setmetatable({}, {
  __index = function(_, picker)
    return function(...)
      return get_fzf()[picker](...)
    end
  end,
})
package.preload["user.fzf"] = function() return fzf end -- for the right-click menu below

-- Until fzf-lua loads, the first vim.ui.select (e.g. code action) loads it and then uses it.
vim.ui.select = function(...)
  get_fzf()
  return vim.ui.select(...)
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

-- LSP ----------------------------------------------------------------------------------------
-- Servers are installed by nix (common.nix); nvim-lspconfig supplies their defaults (command,
-- filetypes, how to find the project root).
--
-- Neovim's built-in LSP keys, kept as-is:
--   K hover docs · grn rename · gra code action · [d / ]d previous/next diagnostic ·
--   <C-w>d diagnostic under cursor · <C-s> (insert mode) signature help

vim.lsp.config("lua_ls", {
  settings = {
    Lua = {
      runtime = { version = "LuaJIT" },
      workspace = { library = { vim.env.VIMRUNTIME }, checkThirdParty = false },
    },
  },
})
-- Completion (blink.cmp): suggestions from the language servers, file paths, snippets and words
-- in the buffer. Ctrl-n / Ctrl-p (or arrows) move, Ctrl-e dismisses, Ctrl-space opens it by hand.
--
-- Tab, like VS Code: accepts the completion menu if it's open, else the grey AI suggestion if
-- there is one, else jumps to the next snippet field, else indents.
local function accept_ai_suggestion()
  local ai = package.loaded["minuet.virtualtext"] -- only once minuet has loaded
  if ai and ai.action.is_visible() then
    vim.schedule(ai.action.accept) -- blink's key handler can't edit text itself; insert right after
    return true
  end
end

require("blink.cmp").setup({
  keymap = {
    preset = "super-tab",
    ["<Tab>"] = { "select_and_accept", accept_ai_suggestion, "snippet_forward", "fallback" },
  },
  completion = {
    documentation = { auto_show = true, auto_show_delay_ms = 300 },
  },
  signature = { enabled = true }, -- parameter hints while typing a call
  fuzzy = { prebuilt_binaries = { download = false } }, -- nix ships the binary
})
vim.lsp.config("*", { capabilities = require("blink.cmp").get_lsp_capabilities() })

-- Inline AI suggestions (minuet): Claude's guess at what comes next, as grey text after the cursor
-- while you type in insert mode. Tab accepts it (see Completion above); typing past it dismisses
-- it. <space>ta turns suggestions on and off. Loaded on first entry to insert mode, so it costs
-- nothing at startup.
--
-- The API key comes from $ANTHROPIC_API_KEY if set, else from Google Secret Manager via gcloud
-- (fetched in the background on first insert, kept in memory only, never written to disk).
local anthropic_secret = { name = "ANTHROPIC_API_KEY_SCRY", project = "reflectionai" }
local anthropic_key_job, anthropic_key
local ai_enabled = true

local function set_ai(enabled, reason)
  ai_enabled = enabled
  if package.loaded["minuet"] then
    vim.cmd("Minuet virtualtext " .. (enabled and "enable" or "disable"))
  end
  vim.notify(reason or ("AI suggestions " .. (enabled and "on" or "off")))
end
map("<leader>ta", function() set_ai(not ai_enabled) end, "AI suggestions on/off")

local function fetch_anthropic_key()
  if vim.env.ANTHROPIC_API_KEY or anthropic_key_job then
    return
  end
  anthropic_key_job = vim.system({
    "gcloud", "secrets", "versions", "access", "latest",
    "--secret=" .. anthropic_secret.name, "--project=" .. anthropic_secret.project,
  }, { text = true })
end

local function get_anthropic_key()
  if vim.env.ANTHROPIC_API_KEY then
    return vim.env.ANTHROPIC_API_KEY
  end
  if anthropic_key == nil then
    local result = anthropic_key_job:wait(10000)
    anthropic_key = result.code == 0 and vim.trim(result.stdout) or false
    if not anthropic_key then
      vim.schedule(function()
        set_ai(false, "AI suggestions off: gcloud couldn't read the Anthropic key\n" .. (result.stderr or ""))
      end)
    end
  end
  return anthropic_key or nil
end

vim.api.nvim_create_autocmd("InsertEnter", {
  group = vim.api.nvim_create_augroup("minuet-lazy", { clear = true }),
  once = true,
  callback = function()
    fetch_anthropic_key()
    require("minuet").setup({
      provider = "claude",
      provider_options = {
        claude = {
          model = "claude-haiku-5-5",
          max_tokens = 256,
          api_key = get_anthropic_key,
          optional = { thinking = { type = "disabled" } }, -- answer straight away: faster, and no tokens spent thinking
        },
      },
      virtualtext = {
        auto_trigger_ft = ai_enabled and { "*" } or {},
        show_on_completion_menu = false, -- don't stack grey text under blink's popup
      },
      debounce = 400, -- wait for a pause in typing before asking
      throttle = 1000, -- and at most one request a second
    })
  end,
})

-- pyright type-checks against the project's virtualenv (olympus: ./bazel_venv.sh creates .venv),
-- else the active one, else whatever python is on PATH.
vim.lsp.config("pyright", {
  before_init = function(_, config)
    local venv = config.root_dir and config.root_dir .. "/.venv" or vim.env.VIRTUAL_ENV
    if venv and vim.uv.fs_stat(venv .. "/bin/python") then
      config.settings.python.pythonPath = venv .. "/bin/python"
    end
  end,
})
vim.lsp.enable({ "pyright", "ruff", "ts_ls", "lua_ls", "nixd" })

vim.api.nvim_create_autocmd("LspAttach", {
  group = vim.api.nvim_create_augroup("lsp-attach", { clear = true }),
  callback = function(event)
    local client = vim.lsp.get_client_by_id(event.data.client_id)
    -- ruff is for lint diagnostics and fixes; pyright answers hover
    if client and client.name == "ruff" then
      client.server_capabilities.hoverProvider = false
    end

    local function bmap(lhs, rhs, desc)
      vim.keymap.set("n", lhs, rhs, { buffer = event.buf, desc = desc })
    end
    -- Lists open in fzf-lua (with preview); a single result jumps straight there
    bmap("gd", fzf.lsp_definitions, "Go to definition")
    bmap("gD", vim.lsp.buf.declaration, "Go to declaration")
    bmap("gy", fzf.lsp_typedefs, "Go to type definition")
    bmap("grr", fzf.lsp_references, "References")
    bmap("gri", fzf.lsp_implementations, "Implementations")
    bmap("<leader>s", fzf.lsp_document_symbols, "Symbols in this file")
    bmap("<leader>S", fzf.lsp_live_workspace_symbols, "Symbols in project")
    bmap("<leader>d", fzf.diagnostics_document, "Diagnostics in this file")
    bmap("<leader>D", fzf.diagnostics_workspace, "Diagnostics in project")
  end,
})

vim.diagnostic.config({
  severity_sort = true,
  virtual_text = { current_line = true }, -- inline message only on the cursor's line
  float = { border = "rounded", source = "if_many" },
})

-- Discoverability ----------------------------------------------------------------------------
-- which-key: pause after <space>, g, [, ], z, " or Ctrl-w and a popup lists what can follow.
-- <space>? lists this buffer's own keys (e.g. the LSP ones).

local wk = require("which-key")
wk.setup({ preset = "helix" })
wk.add({
  { "<leader>f", group = "find" },
  { "<leader>t", group = "toggle" },
  { "<leader>?", function() wk.show({ global = false }) end, desc = "Keys for this buffer" },
})

-- Right-click menu: add LSP actions next to Neovim's "Go to definition" (Ctrl-click also goes
-- to the definition, Ctrl-right-click comes back).
local lsp_menu = {
  { "References", "<Cmd>lua require('user.fzf').lsp_references()<CR>" },
  { "Implementations", "<Cmd>lua require('user.fzf').lsp_implementations()<CR>" },
  { "Hover\\ docs", "<Cmd>lua vim.lsp.buf.hover()<CR>" },
  { "Rename", "<Cmd>lua vim.lsp.buf.rename()<CR>" },
  { "Code\\ action", "<Cmd>lua vim.lsp.buf.code_action()<CR>" },
}
for _, item in ipairs(lsp_menu) do
  vim.cmd(("anoremenu .400 PopUp.%s %s"):format(item[1], item[2]))
end
vim.cmd([[
  aunmenu PopUp.Go\ to\ definition
  anoremenu .399 PopUp.Go\ to\ definition <Cmd>lua vim.lsp.buf.definition()<CR>
  anoremenu .401 PopUp.-lsp- <Nop>
  aunmenu PopUp.How-to\ disable\ mouse
  aunmenu PopUp.-2-
]])
vim.api.nvim_create_autocmd("MenuPopup", {
  group = vim.api.nvim_create_augroup("lsp-popup", { clear = true }),
  callback = function()
    local state = vim.lsp.get_clients({ bufnr = 0 })[1] and "enable" or "disable"
    for _, item in ipairs(lsp_menu) do
      vim.cmd(("anoremenu %s PopUp.%s"):format(state, item[1]))
    end
  end,
})

-- Markdown -----------------------------------------------------------------------------------
-- Markdown files show rendered in place: headings, tables with borders, highlighted code blocks,
-- checkboxes, quotes, links. The line under the cursor shows raw text so you can edit it, and
-- insert mode shows everything raw. <space>tm switches rendering off and on.
require("render-markdown").setup({
  completions = { blink = { enabled = true } }, -- checkbox / callout completions in blink
  latex = { enabled = false }, -- needs a LaTeX parser and converter we don't install
})
map("<leader>tm", "<cmd>RenderMarkdown toggle<CR>", "Markdown rendering on/off")

-- Git ----------------------------------------------------------------------------------------
-- Gutter: │ added/changed lines, _ deleted. ]h / [h jump between changes ("hunks"); <leader>g…
-- acts on them. ih selects a hunk (e.g. dih deletes it, vih selects it).

local gitsigns = require("gitsigns")
gitsigns.setup({
  on_attach = function(buf)
    local function bmap(mode, lhs, rhs, desc)
      vim.keymap.set(mode, lhs, rhs, { buffer = buf, desc = desc })
    end
    local function selected_lines()
      return { vim.fn.line("."), vim.fn.line("v") }
    end
    bmap("n", "]h", function() gitsigns.nav_hunk("next") end, "Next change")
    bmap("n", "[h", function() gitsigns.nav_hunk("prev") end, "Previous change")
    bmap("n", "<leader>gp", gitsigns.preview_hunk_inline, "Preview change")
    bmap("n", "<leader>gs", gitsigns.stage_hunk, "Stage / unstage change")
    bmap("x", "<leader>gs", function() gitsigns.stage_hunk(selected_lines()) end, "Stage selection")
    bmap("n", "<leader>gr", gitsigns.reset_hunk, "Reset change")
    bmap("x", "<leader>gr", function() gitsigns.reset_hunk(selected_lines()) end, "Reset selection")
    bmap("n", "<leader>gS", gitsigns.stage_buffer, "Stage file")
    bmap("n", "<leader>gb", function() gitsigns.blame_line({ full = true }) end, "Blame this line")
    bmap("n", "<leader>gB", gitsigns.toggle_current_line_blame, "Toggle inline blame")
    bmap({ "o", "x" }, "ih", gitsigns.select_hunk, "Change (hunk)")
  end,
})

-- diffview: full-screen side-by-side review. In it, Tab / Shift-Tab step through files, - stages
-- a file, <leader>e toggles the file list, and <leader>gq closes it. Loaded on first use.
local get_diffview = lazy("diffview", function(diffview)
  diffview.setup({
    enhanced_diff_hl = true,
    use_icons = false, -- until icons are added
  })
end, "Diffview")

local function diffview_cmd(cmd)
  return function()
    get_diffview()
    vim.cmd(type(cmd) == "function" and cmd() or cmd)
  end
end

local function default_branch()
  local ref = vim.fn.systemlist({ "git", "rev-parse", "--abbrev-ref", "origin/HEAD" })[1]
  return vim.v.shell_error == 0 and ref or "origin/main"
end

wk.add({ { "<leader>g", group = "git" } })
map("<leader>gd", diffview_cmd("DiffviewOpen"), "Review uncommitted changes")
map("<leader>gm", diffview_cmd(function()
  return "DiffviewOpen " .. default_branch() .. "...HEAD"
end), "Review branch vs main")
map("<leader>gh", diffview_cmd("DiffviewFileHistory %"), "History of this file")
map("<leader>gH", diffview_cmd("DiffviewFileHistory"), "History of the repo")
map("<leader>gq", diffview_cmd("DiffviewClose"), "Close review")
map("<leader>gf", fzf.git_status, "Changed files")
