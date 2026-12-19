-- Bootstrap lazy.nvim (plugin manager)
local lazypath = vim.fn.stdpath("data") .. "/lazy/lazy.nvim"
if not vim.loop.fs_stat(lazypath) then
  vim.fn.system({
    "git",
    "clone",
    "--filter=blob:none",
    "https://github.com/folke/lazy.nvim.git",
    "--branch=stable",
    lazypath,
  })
end
vim.opt.rtp:prepend(lazypath)

-- Install plugins
require("lazy").setup({
  { "junegunn/fzf", build = ":call fzf#install()" }, -- Install fzf binary
  "junegunn/fzf.vim",                                -- fzf.vim integration
  "easymotion/vim-easymotion",                       -- EasyMotion plugin
  { "nvim-tree/nvim-tree.lua",                       -- nvim-tree plugin
  -- "nvim-tree/nvim-web-devicons" is disabled; it shows ? because of iTerm2 - https://github.com/ryanoasis/vim-devicons/issues/198#issuecomment-338769056
    config = function()
      require("nvim-tree").setup({
      -- Left Arrow: go up a dir, Right Arrow/Enter: enter dir or open file, o - expand/collapse, r - rename, a - create
        on_attach = function(bufnr)
          local api = require("nvim-tree.api")
          api.config.mappings.default_on_attach(bufnr)
          local o = { buffer = bufnr, noremap = true, silent = true, nowait = true }
          local last_selected = {} -- dir path -> child path selected when we left that dir
          local function open_or_enter()
            vim.cmd("nohlsearch") -- clear search highlight left over from "/" in the tree
            local node = api.tree.get_node_under_cursor()
            if node.type == "directory" then
              local remembered = last_selected[node.absolute_path]
              api.tree.change_root_to_node()
              if remembered then -- restore selection from before we went up
                vim.schedule(function() api.tree.find_file({ buf = remembered, open = false, focus = true }) end)
              end
            else api.node.open.edit() end
          end
          vim.keymap.set("n", "<CR>", open_or_enter, o)    -- enter dir or open file
          vim.keymap.set("n", "<Right>", open_or_enter, o) -- same
          vim.keymap.set("n", "yc", function()              -- copy file to clipboard
            local node = api.tree.get_node_under_cursor()
            if node and node.absolute_path then
              if vim.fn.has("mac") == 1 then
                vim.fn.system({
                  "osascript", "-e",
                  'set the clipboard to (POSIX file "' .. node.absolute_path .. '")'
                })
                vim.notify("Copied: " .. node.name)
              else
                vim.notify("yc: file copy not supported on this OS", vim.log.levels.WARN)
              end
            end
          end, o)
          vim.keymap.set("n", "<Left>", function()         -- go up, focus the dir we came from
            vim.cmd("nohlsearch") -- clear search highlight left over from "/" in the tree
            local current_root = require("nvim-tree.core").get_explorer().absolute_path
            local cur = api.tree.get_node_under_cursor()
            if cur and cur.absolute_path and cur.absolute_path ~= current_root then
              last_selected[current_root] = cur.absolute_path
            end
            local dir_name = vim.fn.fnamemodify(current_root, ":t")
            api.tree.change_root_to_parent()
            vim.schedule(function()
              api.tree.collapse_all()
              vim.fn.search(dir_name, "w")
            end)
          end, o)
        end,
        view = {
          width = function() return vim.g.nvim_tree_width or 30 end, -- Last used width, 30 by default
        },
        filters = {
          git_ignored = false, -- show git-ignored files (tinted yellow, like IntelliJ); `I` toggles them
        },
        renderer = {
          highlight_git = true, -- color filenames by git status
          add_trailing = true,  -- append `/` to directory names
          icons = {
            show = {
              file = false,         -- Disable file icons
              folder = false,       -- Disable folder icons
              folder_arrow = false, -- Disable folder arrows
              git = false,          -- Disable git status icons
            },
          },
        },
      })
    end,
  },
  -- colorschemes
  "folke/tokyonight.nvim",
  "nickkadutskyi/jb.nvim",
  "rebelot/kanagawa.nvim",
  "AlexvZyl/nordic.nvim",
  -- colorschemes
  "vim-scripts/YankRing.vim",
 {
   "jake-stewart/multicursor.nvim",
   branch = "1.0",
   config = function()
     local mc = require("multicursor-nvim")
     mc.setup()

     local set = vim.keymap.set
     -- Add cursor above/below;
     -- Use M-up/down because S-up/down is used for page up/down; Option+Mouse doesn't work, so keymaps are inconsistent
     set({"n", "x"}, "<M-up>", function() mc.lineAddCursor(-1) end)
     set({"n", "x"}, "<M-down>", function() mc.lineAddCursor(1) end)

     -- Skip cursor above/below
     set({"n", "x"}, "<leader><up>", function() mc.lineSkipCursor(-1) end)
     set({"n", "x"}, "<leader><down>", function() mc.lineSkipCursor(1) end)

    -- Shift + left click enters multicursor mode (Shift+Option + click like IntelliJ can't work: iTerm2 keeps Option-clicks for itself)
    -- Add and remove cursors with Shift + left click; Hold Shift + Drag - like double Fn in Intellij
     set("n", "<S-leftmouse>", mc.handleMouse)
     set("n", "<S-leftdrag>", mc.handleMouseDrag)
     set("n", "<S-leftrelease>", mc.handleMouseRelease)

    -- Exit back to multicursors after Insert; Doesn't work with Esc
    set("n", "<C-c>", function() mc.clearCursors() end)

    -- Mappings defined in a keymap layer only apply when there are
    -- multiple cursors. This lets you have overlapping mappings.
     mc.addKeymapLayer(function(layerSet)
        -- Select a different cursor as the main one.
        layerSet({"n", "x"}, "<left>", mc.prevCursor)
        layerSet({"n", "x"}, "<right>", mc.nextCursor)
        -- Delete the main cursor.
        layerSet({"n", "x"}, "<leader>x", mc.deleteCursor)

        -- Exit multicursor with <C-C>
        -- <Esc> doesn't work, another key shall be pressed to fully exit multicursor, double <Esc> is the fastest way
        layerSet("n", "<C-c>", function()
            if not mc.cursorsEnabled() then
                mc.enableCursors()
            else
                mc.clearCursors()
            end
        end)
    end)

   end
 },
 {
   "sphamba/smear-cursor.nvim",
      opts = {
        stiffness = 0.5,
        trailing_stiffness = 0.5,
        matrix_pixel_threshold = 0.5,
      },
 },
 {
   "f-person/git-blame.nvim",  -- inline git blame for the current line
   event = "VeryLazy",
   opts = {
     enabled = false,  -- off at startup; ,i toggles it on
     date_format = "-%d/%m/%Y",
     message_template = "  <author> • <date> • <summary>",
     message_when_not_committed = "  Not committed yet",
     delay = 0,                                         -- ms before the virtual text shows up
     virtual_text_column = nil,                         -- nil == right after the end of the line
   },
 },
 {
   "MagicDuck/grug-far.nvim",                         -- Find & replace panel for the current file
   cmd = { "GrugFar", "GrugFarWithin" },
   config = function()
     require("grug-far").setup({
       icons = { enabled = false },  -- Nerd Font icons render as ? boxes in this terminal font
     })
     -- Show only Search and Replace inputs: grug-far has no option for this, so drop the other ripgrep
     -- inputs (Files Filter, Flags, Paths) and report Files Filter and Flags as empty, since the engine expects strings.
     -- Paths is set to the file the panel was opened from, so search and replace touch only the current file.
     local rg = require("grug-far.engine.ripgrep")
     rg.inputs = vim.tbl_filter(function(i) return i.name == "search" or i.name == "replacement" end, rg.inputs)
     local inputs = require("grug-far.inputs")
     local get_values = inputs.getValues
     inputs.getValues = function(context, ...)
       local values = get_values(context, ...)
       for _, name in ipairs({ "filesFilter", "flags" }) do values[name] = values[name] or "" end
       values.paths = values.paths or (context.prevBufName or ""):gsub(" ", "\\ ")  -- grug-far splits paths on unescaped spaces
       return values
     end
     -- :w in the panel applies the replacement. grug-far makes the buffer 'nofile' after FileType fires,
     -- so switch it to 'acwrite' on the next tick and handle the write ourselves.
     vim.api.nvim_create_autocmd("FileType", {
       pattern = "grug-far",
       callback = function(ev)
         vim.schedule(function()
           if not vim.api.nvim_buf_is_valid(ev.buf) then return end
           vim.bo[ev.buf].buftype = "acwrite"
           vim.api.nvim_create_autocmd("BufWriteCmd", {
             buffer = ev.buf,
             callback = function() require("grug-far").get_instance(ev.buf):replace() end,
           })
           -- never mark the panel modified, so :q does not complain about unsaved changes
           vim.api.nvim_create_autocmd({ "TextChanged", "TextChangedI", "BufWritePost" }, {
             buffer = ev.buf,
             callback = function() vim.bo[ev.buf].modified = false end,
           })
         end)
       end,
     })
   end,
 },
 {
   "nvim-treesitter/nvim-treesitter",
   branch = "master",
   build = ":TSUpdate",
   dependencies = {
     { "nvim-treesitter/nvim-treesitter-textobjects", branch = "master" },
   },
   config = function()
     require("nvim-treesitter.configs").setup({
       ensure_installed = {
         "lua", "vim", "vimdoc", "bash", "python", "javascript", "typescript",
         "json", "yaml", "markdown", "markdown_inline", "query", "java", "scala",
         "sql", "cpp", "kotlin",
       },
       auto_install = true,
       highlight = { enable = true },
       indent = { enable = true },
       textobjects = {
         select = {
           enable = true,
           lookahead = true,
           keymaps = {
             ["af"] = "@function.outer", ["if"] = "@function.inner",
             ["ac"] = "@class.outer",    ["ic"] = "@class.inner",
             ["aa"] = "@parameter.outer", ["ia"] = "@parameter.inner",
           },
         },
         move = {
           enable = true,
           set_jumps = true,
           goto_next_start = { ["]f"] = "@function.outer", ["]c"] = "@class.outer" },
           goto_previous_start = { ["[f"] = "@function.outer", ["[c"] = "@class.outer" },
         },
       },
     })

     vim.treesitter.language.register("bash", "zsh")
     -- ```shell / ```console fences in markdown: no parser is named "shell"
     vim.treesitter.language.register("bash", "shell")
     vim.treesitter.language.register("bash", "console")
   end,
 },
})

-- Set leader key to comma
vim.g.mapleader = ","

-- Key mappings for fzf.vim commands; Not added: :Commits, :Changes, :Jumps
-- A jump is recorded when you move to a different location via Search, Marks
local opts = { noremap = true, silent = true }
vim.keymap.set("n", "<leader>f", ":Files<CR>", opts)    -- All files,
-- :Files & NvimTree: Ctrl+V - vertical split (instead of :vs), Ctrl+X - horizontal split, Ctrl+T - in a new tab;
-- :Files ../ - open dir above
vim.keymap.set("n", "<leader>b", ":Buffers<CR>", opts)  -- Open buffers
vim.keymap.set("n", "<leader>L", ":Lines<CR>", opts)    -- Lines in buffers
vim.keymap.set("n", "<leader>a", ":Rg<CR>", opts)       -- Ripgrep search
vim.keymap.set("n", "<leader>q", ":Marks<CR>", opts)    -- Marks
vim.keymap.set("n", "<leader>h", ":History:<CR>", opts) -- Applied Commands history
vim.keymap.set("n", "<leader>r", ":History<CR>", opts)  -- File edit history
vim.keymap.set("n", "<leader>m", ":Maps<CR>", opts)     -- Normal-mode key mappings

-- EasyMotion mappings
vim.g.EasyMotion_smartcase = 1  -- lowercase target matches both cases; uppercase matches only uppercase
-- vim.keymap.set("n", "<leader>s", "<Plug>(easymotion-bd-f)", opts)             -- <Leader>s{char} to move to {char}
vim.keymap.set("n", "<leader><leader>", "<Plug>(easymotion-overwin-f2)", opts)          -- move to {char}{char} overwin
vim.keymap.set("n", "<leader>s", "<Plug>(easymotion-sn)", opts)           -- search a string, jump by label to on-screen matches
vim.keymap.set("n", "<leader>l", "<Plug>(easymotion-bd-jk)", opts)               -- Move to a line
vim.keymap.set("n", "<leader>l", "<Plug>(easymotion-overwin-line)", opts)        -- Same but overwin
vim.keymap.set("n", "<leader>w", "<Plug>(easymotion-bd-w)", opts)                -- Move to a word
vim.keymap.set("n", "<leader>e", "<Plug>(easymotion-bd-e)", opts)                -- Move to the end of a word
vim.keymap.set("n", "<leader>w", "<Plug>(easymotion-overwin-w)", opts)           -- Same but overwin
vim.keymap.set({"n", "x", "o"}, "<leader>n", "<Plug>(easymotion-bd-n)", opts)    -- Label every match of the last / search, jump by label

-- Optional: Configure fzf layout
vim.g.fzf_layout = { window = { width = 0.9, height = 0.6 } }

-- Override :Rg to include hidden files (exclude .git); always case insensitive
-- fzf's second-stage filter matches/sorts on the match text only (--nth 4.. skips file:line:col),
-- uses exact substring matching (--exact) instead of loose fuzzy matching, favors matches that
-- start earliest and are shortest (--tiebreak), and starts pre-filtered with the search term
-- so the best/exact matches are grouped at the top instead of raw ripgrep file order.
-- If the first argument contains * or starts with !, it is a file glob for rg --glob
-- (e.g. :Rg *.lua foo, :Rg !*.md foo); the rest is the pattern. "|| true" hides rg's
-- "No files were searched" error when the glob matches no files, so fzf shows an empty list.
vim.cmd([[
  function! RgWithGlob(args, bang) abort
    let l:words = split(a:args)
    let l:glob = ''
    let l:query = a:args
    if !empty(l:words) && (l:words[0] =~# '\*' || l:words[0] =~# '^!')
      let l:glob = ' --glob '.shellescape(l:words[0])
      let l:query = join(l:words[1:])
    endif
    let l:cmd = 'rg --column --line-number --no-heading --color=always --ignore-case --hidden --glob "!.git"'.l:glob.' '.shellescape(l:query)
    if !empty(l:glob)
      let l:cmd .= ' 2>/dev/null || true'
    endif
    call fzf#vim#grep(l:cmd,
      \ {'options': ['--delimiter', ':', '--nth', '4..', '--exact', '--tiebreak=begin,length', '--cycle','--query', l:query]},
      \ a:bang)
  endfunction
  command! -bang -nargs=* Rg call RgWithGlob(<q-args>, <bang>0)
]])

-- YankRing
-- After a paste (p/P), <C-p> / <C-n> cycle the pasted text through older / newer yankring entries.
local yr_sel -- visual selection to replace; nil when the ring was opened from normal mode
vim.keymap.set("n", "<leader>y", function()
  yr_sel = nil
  vim.cmd("YRShow")
end, { noremap = true, silent = true })

-- Visual mode: open the ring, <CR>/p/double-click on an entry replaces the selection with it.
-- YankRing's own window only pastes in normal mode, so paste, undo, then re-apply as a visual P.
local function yr_replace()
  local elem = vim.api.nvim_get_current_line():match("^%s*(%d+)")
  if not elem then return end
  local sel = yr_sel
  local ybuf = vim.api.nvim_get_current_buf()
  vim.cmd("wincmd p")
  vim.cmd("YRGetElem " .. elem)
  if sel then
    vim.cmd("silent! normal! u")
    vim.fn.setpos("'<", sel.s)
    vim.fn.setpos("'>", sel.e)
    vim.cmd("normal! gvP")
  end
  pcall(vim.cmd, "bdelete " .. ybuf)
end

vim.keymap.set("x", "<leader>y", function()
  vim.cmd("normal! \27") -- leave visual mode, sets '< and '>
  yr_sel = { s = vim.fn.getpos("'<"), e = vim.fn.getpos("'>") }
  vim.cmd("YRShow")
  for _, key in ipairs({ "<CR>", "p", "<2-LeftMouse>" }) do
    vim.keymap.set("n", key, yr_replace, { buffer = true, silent = true })
  end
end, { noremap = true, silent = true })

-- git-blame: <leader>g toggles the inline blame, <leader>o opens the commit in the browser
vim.keymap.set("n", "<leader>g", ":GitBlameToggle<CR>", opts)
vim.keymap.set("n", "<leader>o", ":GitBlameOpenCommitURL<CR>", opts)

-- grug-far: <leader>R opens the find & replace panel for the current file, prefilled with the word under cursor / visual selection.
-- In the panel: type Search / Replacement; :w or <localleader>r replaces all,
-- <localleader>s syncs edits made in the results list back to the file, q closes.
local function grug_far_current_file(open)
  return function()
    if vim.bo.buftype ~= "" or vim.api.nvim_buf_get_name(0) == "" then
      vim.notify("grug-far: current buffer is not a file", vim.log.levels.WARN)
      return
    end
    open(require("grug-far"))
  end
end
vim.keymap.set("n", "<leader>R", grug_far_current_file(function(gf)
  gf.open({ prefills = { search = vim.fn.expand("<cword>") } })
end), opts)
vim.keymap.set("x", "<leader>R", grug_far_current_file(function(gf) gf.with_visual_selection() end), opts)

vim.cmd([[colorscheme jb]]) -- kanagawa, tokyonight-moon, tokyonight-storm

vim.opt.ttimeoutlen = 0 -- process ESC sequences immediately so Option+key combos work in popups in Command mode

-- Make possible navigation with Option+Left Arrow and Option+Right Arrow
-- <Esc>b == Option+Left Arrow; <Esc>f == Option+Right Arrow; https://superuser.com/a/635550
-- Mapped as <M-b> / <M-f> (nvim reads Esc+b / Esc+f as those), not <Esc>b / <Esc>f: an <Esc>... mapping makes a lone <Esc>
-- wait for the next key, forever while multicursor is active (it sets 'notimeout')
-- Normal mode
vim.keymap.set('n', '<M-b>', 'b', { noremap = true })
vim.keymap.set('n', '<M-f>', 'e', { noremap = true })
-- Insert mode
vim.keymap.set('i', '<M-b>', '<C-o>b', { noremap = true })
vim.keymap.set('i', '<M-f>', '<C-o>e<C-o>a', { noremap = true })
-- Same for Command mode wildmenu: slash-aware word navigation
vim.keymap.set('c', '<M-b>', function()
  local line = vim.fn.getcmdline()
  local pos = vim.fn.getcmdpos() - 1
  while pos >= 1 and line:sub(pos, pos):match('[%s/]') do pos = pos - 1 end
  while pos >= 1 and not line:sub(pos, pos):match('[%s/]') do pos = pos - 1 end
  vim.fn.setcmdline(line, pos + 1)
end, { noremap = true })
vim.keymap.set('c', '<M-f>', function()
  local line = vim.fn.getcmdline()
  local pos = vim.fn.getcmdpos()
  while pos <= #line and not line:sub(pos, pos):match('[%s/]') do pos = pos + 1 end
  while pos <= #line and line:sub(pos, pos):match('[%s/]') do pos = pos + 1 end
  vim.fn.setcmdline(line, pos)
end, { noremap = true })

-- Up/Down Arrow in Command mode wildmenu: navigate list
vim.keymap.set('c', '<Down>', '<C-N>', { noremap = true })
vim.keymap.set('c', '<Up>', '<C-P>', { noremap = true })
-- Right Arrow in Command mode wildmenu: commit current completion and dive into directory
vim.keymap.set('c', '<Right>', function()
  if vim.fn.wildmenumode() == 1 then
    vim.schedule(function()
      local line = vim.fn.getcmdline():gsub('%s+$', '')
      vim.fn.setcmdline(line)
    end)
    return ' '  -- space commits the wildmenu selection; schedule cleans it up
  end
  return '<Right>'
end, { expr = true, noremap = true })

vim.opt.clipboard = "unnamedplus" -- Use default system clipboard
vim.opt.number = true

-- Tab == 4 spaces
vim.opt.tabstop = 4
vim.opt.shiftwidth = 4
vim.opt.expandtab = true

-- Search with "/" is case insensitive by default
vim.opt.ignorecase = true

-- "/" and "?" search from the visible screen: start at the top (bottom for "?") of the window, so the
-- first match shown is one on screen instead of the next match after the cursor (possibly far away).
-- Esc, or a search that finds nothing, puts the cursor and view back where they were.
local function screen_search(key)
  local view = vim.fn.winsaveview()
  local start
  if key == '/' then
    start = { vim.fn.line('w0'), 0 }
  else
    local last = vim.fn.line('w$')
    start = { last, math.max(#vim.fn.getline(last) - 1, 0) }
  end
  vim.api.nvim_win_set_cursor(0, start)
  vim.fn.winrestview({ topline = view.topline, leftcol = view.leftcol })
  vim.api.nvim_create_autocmd('CmdlineLeave', {
    once = true,
    callback = function()
      local aborted = vim.v.event.abort
      vim.schedule(function()
        local cur = vim.api.nvim_win_get_cursor(0)
        if aborted or (cur[1] == start[1] and cur[2] == start[2]) then
          vim.fn.winrestview(view)
        end
      end)
    end,
  })
  vim.api.nvim_feedkeys((vim.v.count > 0 and vim.v.count or '') .. key, 'ni', false)
end
vim.keymap.set('n', '/', function() screen_search('/') end)
vim.keymap.set('n', '?', function() screen_search('?') end)

-- Clear search highlighting after pressing Enter
vim.api.nvim_set_keymap('n', '<CR>', ':nohlsearch<CR>', { noremap = true, silent = true })

local opts = { noremap = true }

-- C-A & C-E aliases
-- Normal mode
vim.keymap.set('n', '<C-A>', '0', opts)
vim.keymap.set('n', '<C-E>', '$', opts)

-- Insert mode
vim.keymap.set('i', '<C-A>', '<Home>', opts)
vim.keymap.set('i', '<C-E>', '<End>', opts)

-- Visual/Select mode
vim.keymap.set('x', '<C-A>', '<Home>', opts)
vim.keymap.set('x', '<C-E>', '<End>', opts)

-- Command mode
vim.keymap.set('c', '<C-A>', '<Home>', opts)
vim.keymap.set('c', '<C-E>', '<End>', opts)

-- Cmd+Shift+Left / Cmd+Shift+Right in Insert mode: select to line start / end (like IntelliJ)
-- Cmd+Option+Left / Cmd+Option+Right in Insert mode: select previous / next word, press again to extend
-- In Normal mode the same keys start Visual mode from the char under the cursor (v0 / to line end / vb / ve).
-- The terminal must send them as <S-Home> / <S-End> / <M-S-Left> / <M-S-Right>. iTerm2 does Cmd+Option on its own;
-- for Cmd+Shift add Profiles > Keys > Key Bindings > "Send Escape Sequence" [1;2H / [1;2F.
-- Visual mode is entered via <C-o>, so <Esc>, d, c, y return to Insert mode.
local function line_chars(from, to) -- characters of the current line between byte columns from..to
  return vim.fn.split(vim.fn.getline('.'):sub(from, to), [[\zs]])
end
local function char_class(ch) -- 0 blank, 1 punctuation, 2 keyword: the word classes of "w" / "b"
  if ch:match('^%s$') then return 0 end
  return vim.fn.match(ch, [[\k]]) == 0 and 2 or 1
end
local function word_len(chars) -- blanks, then one run of the same class (IntelliJ's next / previous word)
  local i = 1
  while chars[i] and char_class(chars[i]) == 0 do i = i + 1 end
  local class = chars[i] and char_class(chars[i])
  while chars[i] and char_class(chars[i]) == class do i = i + 1 end
  return i - 1
end
local function select_left(n) -- select n chars before the cursor
  if n == 0 then return '' end
  return '<Left><C-o>v' .. (n > 1 and ((n - 1) .. 'h') or '')
end
local function select_right(n, start) -- select n chars from the cursor on; start: keys that start Visual mode
  if n == 0 then return '' end
  return (start or '<C-o>v') .. (n > 1 and ((n - 1) .. 'l') or '') -- "l", not "$": "v$" would also select the line break
end
local function before_cursor() return line_chars(1, vim.fn.col('.') - 1) end
local function after_cursor() return line_chars(vim.fn.col('.')) end
local select_opts = { expr = true, noremap = true }
vim.keymap.set('i', '<S-Home>', function() return select_left(#before_cursor()) end, select_opts)
vim.keymap.set('i', '<S-End>', function() return select_right(#after_cursor()) end, select_opts)
vim.keymap.set('i', '<M-S-Left>', function() return select_left(word_len(vim.fn.reverse(before_cursor()))) end, select_opts)
vim.keymap.set('i', '<M-S-Right>', function() return select_right(word_len(after_cursor())) end, select_opts)
-- Pressed again while the selection is active: extend it by a word
vim.keymap.set('x', '<M-S-Left>', 'b', { noremap = true })
vim.keymap.set('x', '<M-S-Right>', 'e', { noremap = true })
-- Backspace deletes the selection (by default it only moves left); nothing is put in a register (or the clipboard).
-- A selection started from Insert mode returns to it.
vim.keymap.set('x', '<BS>', '"_d', { noremap = true })
vim.keymap.set('n', '<S-Home>', 'v0', { noremap = true })
vim.keymap.set('n', '<S-End>', function() return select_right(#after_cursor(), 'v') end, select_opts)
vim.keymap.set('n', '<M-S-Left>', 'vb', { noremap = true })
vim.keymap.set('n', '<M-S-Right>', 've', { noremap = true })

-- nvim-tree: keymaps
vim.keymap.set("n", "<leader>1", ":NvimTreeToggle<CR>", opts)   -- Toggle nvim-tree display
vim.keymap.set("n", "<leader>2", function()
  require("nvim-tree.api").tree.find_file({ open = true, focus = true, update_root = true })
end, opts) -- Open nvim-tree with current file selected, updating root if needed

-- nvim-tree: remember the width after manual resize, so it survives close/reopen
vim.api.nvim_create_autocmd("WinResized", {
  callback = function()
    for _, win in ipairs(vim.v.event.windows or {}) do
      local buf = vim.api.nvim_win_get_buf(win)
      if vim.bo[buf].filetype == "NvimTree" then
        vim.g.nvim_tree_width = vim.api.nvim_win_get_width(win)
      end
    end
  end,
})

-- nvim-tree: directories in blue
vim.api.nvim_set_hl(0, "NvimTreeFolderName",       { fg = "#6aaade" })
vim.api.nvim_set_hl(0, "NvimTreeOpenedFolderName", { fg = "#6aaade" })
vim.api.nvim_set_hl(0, "NvimTreeEmptyFolderName",  { fg = "#6aaade" })

-- Git-ignored files tinted olive-yellow, like IntelliJ (Darcula "Ignored" file status color):
-- in nvim-tree, in the statusline file name and in the tabline
local git_ignored_fg = "#848504"
local function set_git_ignored_hl()
  vim.api.nvim_set_hl(0, "NvimTreeGitFileIgnoredHL",   { fg = git_ignored_fg })
  vim.api.nvim_set_hl(0, "NvimTreeGitFolderIgnoredHL", { fg = git_ignored_fg })
  -- statusline/tabline groups keep the bar's background, only the text color changes
  for group, base in pairs({
    GitIgnoredStatusLine   = "StatusLine",
    GitIgnoredStatusLineNC = "StatusLineNC",
    GitIgnoredTabLine      = "TabLine",
    GitIgnoredTabLineSel   = "TabLineSel",
  }) do
    local hl = vim.api.nvim_get_hl(0, { name = base, link = false })
    vim.api.nvim_set_hl(0, group, { fg = git_ignored_fg, bg = hl.bg, ctermbg = hl.ctermbg })
  end
end
set_git_ignored_hl()
vim.api.nvim_create_autocmd("ColorScheme", { callback = set_git_ignored_hl })

-- vim.b.git_ignored: true when the buffer's file is ignored by git (checked async, refreshed on enter/write)
vim.api.nvim_create_autocmd({ "BufEnter", "BufWritePost", "BufFilePost" }, {
  callback = function(args)
    local buf = args.buf
    local path = vim.api.nvim_buf_get_name(buf)
    if vim.bo[buf].buftype ~= "" or path == "" then return end
    vim.system({ "git", "check-ignore", "-q", path }, { cwd = vim.fn.fnamemodify(path, ":h") }, function(res)
      vim.schedule(function()
        if not vim.api.nvim_buf_is_valid(buf) then return end
        local ignored = res.code == 0 -- 1: not ignored, 128: not a repo / dir missing
        if vim.b[buf].git_ignored ~= ignored then
          vim.b[buf].git_ignored = ignored
          vim.cmd("redrawstatus! | redrawtabline")
        end
      end)
    end)
  end,
})

-- Statusline: the built-in default (with ruler), file name tinted when git-ignored
function _G.statusline_filename()
  local win = vim.g.statusline_winid or vim.api.nvim_get_current_win()
  local buf = vim.api.nvim_win_get_buf(win)
  if not vim.b[buf].git_ignored then return "%f" end
  local hl = win == vim.api.nvim_get_current_win() and "GitIgnoredStatusLine" or "GitIgnoredStatusLineNC"
  return "%#" .. hl .. "#%f%*"
end
vim.opt.statusline = "%<%{%v:lua.statusline_filename()%} %h%w%m%r%=%-14.(%l,%c%V%) %P"

-- Tabline: like the built-in one (window count, modified flag, file name), tinted when git-ignored
function _G.tabline()
  local s = ""
  local current = vim.api.nvim_get_current_tabpage()
  for i, tab in ipairs(vim.api.nvim_list_tabpages()) do
    local sel = tab == current
    local win = vim.api.nvim_tabpage_get_win(tab)
    local buf = vim.api.nvim_win_get_buf(win)
    local name = vim.api.nvim_buf_get_name(buf)
    name = name == "" and "[No Name]" or vim.fn.pathshorten(vim.fn.fnamemodify(name, ":~:."))
    local nwins = #vim.tbl_filter(function(w)
      return vim.api.nvim_win_get_config(w).relative == ""
    end, vim.api.nvim_tabpage_list_wins(tab))
    local flags = (nwins > 1 and nwins or "") .. (vim.bo[buf].modified and "+" or "")
    local base = sel and "TabLineSel" or "TabLine"
    local name_hl = vim.b[buf].git_ignored and ("GitIgnored" .. base) or base
    s = s .. "%" .. i .. "T%#" .. base .. "# " .. (flags ~= "" and flags .. " " or "")
      .. "%#" .. name_hl .. "#" .. name .. "%#" .. base .. "# "
  end
  return s .. "%#TabLineFill#%T"
end
vim.opt.tabline = "%!v:lua.tabline()"

-- Highlight yanked text
vim.api.nvim_create_augroup('YankHighlight', {clear = true})
vim.api.nvim_create_autocmd('TextYankPost', {
  group = 'YankHighlight',
  callback = function()
    vim.highlight.on_yank({higroup = 'IncSearch', timeout = 1})
  end,
})

-- Delete word before cursor with Option+Backspace
vim.api.nvim_set_keymap('n', '<A-BS>', 'vb"_d', { noremap = true, silent = true })
-- Delete word after cursor with Option+Fn+Backspace
vim.api.nvim_set_keymap('n', '<A-d>', 'dw', { noremap = true, silent = true })
-- The same in Command mode
vim.api.nvim_set_keymap('c', '<A-BS>', '<C-W>', { noremap = true })
vim.keymap.set('c', '<M-d>', function()
  local line = vim.fn.getcmdline()
  local pos = vim.fn.getcmdpos() - 1  -- 0-indexed cursor position
  local new_pos = pos
  while new_pos < #line and not line:sub(new_pos + 1, new_pos + 1):match('[%s/]') do
    new_pos = new_pos + 1
  end
  while new_pos < #line and line:sub(new_pos + 1, new_pos + 1):match('[%s/]') do
    new_pos = new_pos + 1
  end
  vim.fn.setcmdline(line:sub(1, pos) .. line:sub(new_pos + 1), pos + 1)
end, { noremap = true })
-- The same in Insert mode, by IntelliJ's word rules (see word_len); iTerm2 sends Esc+DEL / Esc+d.
-- Nothing is put in a register (or the clipboard).
local function delete_left(n) -- n chars before the cursor; at line start join with the previous line
  if n == 0 then return '<BS>' end
  return string.rep('<C-g>U<Left><Del>', n) -- not <BS>: with 'smarttab' it deletes a whole 'shiftwidth' of indent
end
local function delete_right(n) -- n chars from the cursor on; at line end join with the next line
  return n == 0 and '<Del>' or string.rep('<Del>', n)
end
vim.keymap.set('i', '<A-BS>', function() return delete_left(word_len(vim.fn.reverse(before_cursor()))) end, select_opts)
vim.keymap.set('i', '<A-d>', function() return delete_right(word_len(after_cursor())) end, select_opts)

-- Markdown flags any "_" between word chars as markdownError (it looks like
-- an unmatched italic marker), which renders as a typo-style squiggle on
-- snake_case identifiers, register names, URLs, etc. Not useful for notes.
vim.api.nvim_set_hl(0, "markdownError", { link = "Normal" })

-- Markdown: plain text color inside ``` fenced blocks (fences without a
-- language get no injection, so the whole block was painted string-green).
-- Inline `code` spans keep their green (@markup.raw.markdown_inline).
vim.api.nvim_set_hl(0, "@markup.raw.block.markdown", { link = "Normal" })
vim.api.nvim_set_hl(0, "markdownCodeBlock", { link = "Normal" })

-- Markdown: fold sections under # / ## / ### heading
-- za toggles fold under cursor; zc toggles the enclosing # / ## / ### section;
-- [z / ]z jump to start/end of current fold.
vim.api.nvim_create_autocmd("FileType", {
  pattern = "markdown",
  callback = function()
    vim.opt_local.foldmethod = "expr"
    vim.opt_local.foldexpr = "v:lua.vim.treesitter.foldexpr()"
    vim.opt_local.foldlevel = 99
    vim.keymap.set("n", "zc", function()
      -- Walk up the treesitter tree to the nearest section headed by # / ## / ###
      -- (#### and deeper sections are skipped, so their parent ### folds instead)
      local node = vim.treesitter.get_node()
      while node do
        if node:type() == "section" then
          local marker = node:child(0) and node:child(0):child(0)
          if marker and marker:type():match("^atx_h[123]_marker$") then break end
        end
        node = node:parent()
      end
      if not node then return end
      local lnum = node:start() + 1  -- heading line; its innermost fold is the section
      if vim.fn.foldclosed(lnum) ~= -1 then
        vim.cmd(lnum .. "foldopen")
      else
        vim.cmd(lnum .. "foldclose")
      end
    end, { buffer = true, desc = "Toggle enclosing # / ## / ### section fold" })
  end,
})

-- Fix Python exception keywords (try/except) highlight errors to use Keyword color
vim.api.nvim_set_hl(0, "pythonException", { link = "Keyword" })
vim.api.nvim_set_hl(0, "pythonInclude", { link = "Keyword" })

-- Files under a .zsh/ dir (aliases, functions, ssh-tint, etc.) have no extension
-- or shebang to detect from, so they'd otherwise get no filetype/highlighting
vim.filetype.add({ pattern = { [".*/%.zsh/.*"] = "zsh" } })

-- Map ZQ in normal mode to quit all without saving qa!
vim.keymap.set('n', 'ZQ', ':qa!<CR>', { noremap = true, silent = true })

-- Make lowercase marks (m, ', `) global (uppercase) instead of buffer-local
for c in ("abcdefghijklmnopqrstuvwxyz"):gmatch(".") do
  local C = c:upper()
  vim.keymap.set("n", "m" .. c, "m" .. C)
  vim.keymap.set("n", "'" .. c, "'" .. C)
  vim.keymap.set("n", "`" .. c, "`" .. C)
end

-- :ClearRegisters empties named, numbered, search, small-delete, unnamed and clipboard registers
vim.api.nvim_create_user_command('ClearRegisters', function()
  for r in ('abcdefghijklmnopqrstuvwxyz0123456789/-"*+'):gmatch('.') do
    vim.fn.setreg(r, '')
  end
end, {})

-- :ClearYankRing empties the YankRing history (alias for YankRing's :YRClear)
vim.api.nvim_create_user_command('ClearYankRing', 'YRClear', {})
