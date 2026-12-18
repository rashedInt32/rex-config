-- My Rex config. https://github.com/rashedInt32/rex-config
--
-- Rex (https://www.superlogical.com/rex) is a terminal whose sessions run on a
-- server, so they stay alive when the app quits. This file gives Rex the keys
-- my fingers already know from two other tools:
--
--   Ghostty   my other terminal. cmd and ctrl chords for panes, tabs, font.
--             (~/.config/ghostty/config)
--   sluice    my tmux-style session manager. A ctrl+a prefix, then one key.
--             (~/.config/sluice/config, https://github.com/rashedInt32/sluice)
--
-- The same move does the same thing in all three, so I never stop to think
-- about which terminal I am in.
--
-- How to read a binding
--   rex.bind("cmd+h", ...)       One chord: hold cmd and press h.
--   rex.bind("ctrl+a>s", ...)    A sequence: press ctrl+a, let go, press s.
--                                The comments call this "prefix+s".
--   rex.bind("resize/h", ...)    Plain h, but only while the mode named
--                                "resize" is on.
--   The second argument is the action to run. The third, when there is one,
--   holds the action's arguments.
--
-- Rex's words
--   session   A workspace on the server. It keeps running in the background.
--   window    What the app shows as a tab. A session has one or more.
--   block     A pane inside a tab. Usually a terminal.
--   layer     A group of panes in a tab. A floating layer sits on top.
--
-- What is in this file, in order
--   1. Resume rules    Programs Rex may start again after a server restart.
--   2. Ghostty keys    Panes, tabs and font size, with no prefix.
--   3. Actions         My own commands in Lua: project, worktree, session
--                      and tab pickers, and a few small toggles.
--   4. Prefix keys     Every ctrl+a key, each with a comment that says what
--                      it does and why it is on that key.
--
-- After an edit:  rex config check && rex config reload

-- 1. Resume rules ---------------------------------------------------------------
-- When the Rex server restarts, it can start the programs that were running
-- in each pane again. It only does so for commands that a rule here trusts.

-- Claude Code. Rex already knows how to resume it, so there is no rule to
-- write. These two lines only say: keep two environment variables when you
-- do. My zshrc starts Claude through a small wrapper that sets them inside
-- Rex. They put Claude on its classic renderer, and that is what lets Rex
-- scroll it smoothly, pixel by pixel. A resumed Claude does not go through
-- the wrapper, so without "keep" it would come back without them. Only a
-- Claude that was started through the wrapper has them to keep.
-- Needs Rex server 0.1.0-preview.27 or newer.
rex.set("resume.trust.claude.env.CLAUDE_CODE_DISABLE_ALTERNATE_SCREEN", "keep")
rex.set("resume.trust.claude.env.CLAUDE_CODE_FORCE_SYNC_OUTPUT", "keep")

-- Programs that don't report themselves to Rex. `detect = true` tells Rex to
-- notice them by their command line. After a server restart Rex starts them
-- again in the same folder.
--   ssh       Any host. -A and -p <port> are kept when it is started again.
--   lazygit   Started again as plain `lazygit`.
rex.set("resume.trust.ssh", {
  command = { "ssh", rex.match.any },
  flags   = { ["-A"] = "keep", ["-p"] = { "keep", values = 1 } },
  detect  = true,
})
rex.set("resume.trust.lazygit", { command = { "lazygit" }, detect = true })
-- nvim comes back inside its saved session. persistence.nvim saves the folder's
-- session when nvim exits, and also when Rex kills the pane (tested 2026-12-04),
-- so `run` reopens that session. Only plain `nvim` and `nvim .` match: a
-- matcher such as rex.match.any next to a fixed `run` makes every config load
-- show a warning, so `nvim file.ts` panes come back as a shell instead.
local nvim_back = { "nvim", "-c", "lua require('persistence').load()" }
rex.set("resume.trust.nvim", {                 -- plain `nvim`, and nvim_back itself
  command = { "nvim" },
  flags   = { ["-c"] = { "drop", values = 1 } },
  run     = nvim_back,
  detect  = true,
})
rex.set("resume.trust.nvim_dot", {             -- `nvim .`
  command = { "nvim", "." },
  run     = nvim_back,
  detect  = true,
})

-- 2. Ghostty keys ---------------------------------------------------------------
-- The chords from my Ghostty config. None of them needs the prefix.

-- Move focus to the pane on that side. These four are the Ghostty set: cmd
-- for left and right, ctrl for down and up.
rex.bind("cmd+h", "pane.focus", { direction = "left" })
rex.bind("ctrl+j", "pane.focus", { direction = "down" })
rex.bind("ctrl+k", "pane.focus", { direction = "up" })
rex.bind("cmd+l", "pane.focus", { direction = "right" })
-- Rex only: down and up on cmd as well. Now cmd+h/j/k/l covers all four
-- sides with one modifier, and the Ghostty habit above still works.
rex.bind("cmd+j", "pane.focus", { direction = "down" })
rex.bind("cmd+k", "pane.focus", { direction = "up" })

-- Rex only: inside Rex's own lists, ctrl+j and ctrl+k move the highlight down
-- and up, like fzf in my sluice pickers. The lists are the command palette,
-- where all my prefix pickers open, the session switcher, and View Activity.
-- These keys count only while that list is open, so ctrl+j and ctrl+k still
-- move between panes everywhere else.
for _, list in ipairs({ "palette", "switcher", "activity" }) do
  rex.bind(list .. "/ctrl+j", "client.list.next")
  rex.bind(list .. "/ctrl+k", "client.list.previous")
end

-- Split the focused pane. The new pane opens on the side the letter points
-- to: h puts it on the left, j below, k above, l on the right.
rex.bind("ctrl+shift+h", "pane.split", { direction = "left" })
rex.bind("ctrl+shift+j", "pane.split", { direction = "down" })
rex.bind("ctrl+shift+k", "pane.split", { direction = "up" })
rex.bind("ctrl+shift+l", "pane.split", { direction = "right" })
-- Two more splits live in section 4: ctrl+- splits below, ctrl+= splits right.

-- Zoom: the focused pane fills the whole tab. Press again to get the other
-- panes back. This is Rex's own default key. It is listed so every pane key
-- is in one place.
rex.bind("cmd+shift+enter", "pane.zoom")

-- New tab in the current session.
rex.bind("cmd+t", "client.tab.new")

-- Font size: bigger, smaller, and back to the size set in Settings.
rex.bind("cmd+=", "client.font.increase")
rex.bind("cmd+-", "client.font.decrease")
rex.bind("cmd+0", "client.font.reset")

-- Read this file again. Nothing restarts and every session keeps running.
rex.bind("cmd+shift+r", "client.config.reload")

-- Open Rex's Settings window, on the key every Mac app uses for it.
rex.bind("cmd+,", "client.settings")

-- 3. Actions --------------------------------------------------------------------
-- An action is a named command. Rex ships many of its own, such as pane.split
-- and session.next. The ones from here to section 4 are mine, written in Lua.
-- Each has a title, so it also shows in the command palette (prefix+?), and
-- each gets its key in section 4.

-- session_jump, on prefix+1..9: go to a session by its number. Sessions are
-- numbered in the order they were created, like sluice does. Session IDs are
-- time-ordered, so sorting them gives that order.
rex.action{
  name  = "session_jump",
  title = "Go to Session by Number",
  args  = { index = "integer" },
  run   = function(ctx, args)
    local r, err = rex.call("session.list")
    if r == nil then error(err, 0) end
    local sessions = r.sessions
    table.sort(sessions, function(a, b) return a.session_id < b.session_id end)
    local pick = sessions[args.index]
    if pick == nil then return end
    rex.client.queue("session.select", { session_id = pick.session_id })
  end,
}

-- A new Rex terminal starts at 80x24 and the app resizes it about 0.1 s later,
-- after fzf has drawn, so the picker drew twice and its border jumped. rex-pick
-- records the size the app gives the layer in this file, one line per window
-- shape. The next layer in that shape starts at that size and fzf draws once.
local picker_sizes = os.getenv("HOME") .. "/.cache/rex-pick/sizes"

-- Rex doesn't report a window's size, so the focused pane's size and its place
-- in the window stand in for it. Nil when there is no pane to measure.
local function window_shape(ctx)
  local ok, sz = pcall(rex.block.call, "com.superlogical.terminal", "size", {})
  if not ok or sz == nil or sz.columns == nil then return nil end
  local rect = ""
  local vok, view = pcall(rex.call, "session.view", { session_id = ctx.session_id })
  if vok and view ~= nil then
    local stack = { view }
    while #stack > 0 do
      local node = table.remove(stack)
      if node.block_id == ctx.block_id and type(node.rect) == "table" then
        rect = table.concat(node.rect, ",")
        break
      end
      for _, v in pairs(node) do
        if type(v) == "table" then stack[#stack + 1] = v end
      end
    end
  end
  return sz.columns .. "x" .. sz.rows .. "@" .. (sz.cell_width_px or 0) .. "x"
    .. (sz.cell_height_px or 0) .. "[" .. rect .. "]"
end

local function learned_size(shape)
  local f = shape and io.open(picker_sizes, "r")
  if not f then return nil end
  local found
  for line in f:lines() do
    local k, c, r, w, h = line:match("^(%S+) (%d+) (%d+) (%d+) (%d+)$")
    if k == shape then
      found = { columns = tonumber(c), rows = tonumber(r),
        cell_width_px = tonumber(w), cell_height_px = tonumber(h) }
    end
  end
  f:close()
  return found
end

-- The fzf versions of the sluice pickers, in a floating layer opened in the
-- focused pane's directory. ~/.config/rex/bin/rex-pick does the rest. The
-- native pickers below fall back to these, and each stays in the palette.
local function picker(name)
  return function(ctx, args)
    local home = os.getenv("HOME")
    local shape = window_shape(ctx)
    local size = learned_size(shape)
    -- SLUICE_REX_FROM: the pane you pressed the key in. The layer takes focus,
    -- so without it the session picker would preview itself.
    -- REX_PICK_SHAPE: the line rex-pick records the layer's size under.
    local command = { "/usr/bin/env", "SLUICE_REX_FROM=" .. (ctx.block_id or ""),
      "REX_PICK_SHAPE=" .. (shape or ""),
      home .. "/.config/rex/bin/rex-pick", name, ctx.client_id or "" }
    local cwd
    local ok, r = pcall(rex.block.call, "com.superlogical.terminal", "pwd", {})
    if ok and r ~= nil and r.pwd then
      -- pwd comes as file://host/path with %XX escapes
      cwd = r.pwd:gsub("^file://[^/]*", ""):gsub("%%(%x%x)", function(h)
        return string.char(tonumber(h, 16))
      end)
    end
    local called, layer, err = pcall(rex.session.new_layer, {
      bounds = { 0.15, 0.12, 0.7, 0.76 },
      focus  = true,
      layout = rex.layout.block{
        flavor  = "com.superlogical.terminal.shell",
        options = { command = command, cwd = cwd,
          size = size and { columns = size.columns, rows = size.rows } or nil },
      },
    })
    if called and err == nil then
      local blk = layer and layer.block_ids and layer.block_ids[1]
      if blk and size then
        -- The size option leaves the pixel size at 0. The app fills it in
        -- later, and that resize makes fzf clear and redraw. Set it now,
        -- before the picker starts, so the app's resize changes nothing.
        pcall(rex.block.call, "com.superlogical.terminal", "resize", {
          block_id = blk, columns = size.columns, rows = size.rows,
          cell_width_px = size.cell_width_px, cell_height_px = size.cell_height_px })
      end
      return
    end

    -- No session open, so there is no window to float over. Run the picker
    -- as its own session instead. rex-pick destroys that session when it
    -- exits, whether you pick or cancel.
    command[#command + 1] = "standalone"
    local s, serr = rex.call("session.create", {
      label = "picker",
      initial_windows = { {
        layout = { block = {
          flavor  = "com.superlogical.terminal.shell",
          options = { command = command, cwd = home },
        } },
      } },
    })
    if s == nil then error(serr, 0) end
    rex.client.queue("session.select", { session_id = s.session_id })
  end
end

-- Native pickers --------------------------------------------------------------
-- prefix+s, g, t, f and y run in Rex's own command palette (rex.ui.pick). The
-- app draws it at once, so no terminal starts and no empty card shows first.
-- They do what the sluice scripts in ~/.config/sluice/bin do and give sessions
-- the same names, so a project lands on one session in sluice and in Rex.
-- When no Rex app here can show the palette, the fzf version runs instead.
-- Each fzf version also stays in the command palette, named "... in fzf".
local home = os.getenv("HOME")
local sluice_bin = home .. "/.cargo/bin/sluice"

-- The focused pane's directory, or nil. pwd comes as file://host/path with
-- %XX escapes.
local function focused_dir()
  local ok, r = pcall(rex.block.call, "com.superlogical.terminal", "pwd", {})
  if not ok or r == nil or type(r.pwd) ~= "string" then return nil end
  return (r.pwd:gsub("^file://[^/]*", ""):gsub("%%(%x%x)", function(h)
    return string.char(tonumber(h, 16))
  end))
end

-- The last part of a path, as basename prints it.
local function basename(path)
  return path:match("([^/]+)/*$") or path
end

-- A path with the home folder written as ~.
local function tilde(path)
  if type(path) ~= "string" then return "" end
  if path:sub(1, #home) == home then return "~" .. path:sub(#home + 1) end
  return path
end

-- The POSIX cksum of s as a string of digits: the hash the sluice scripts use.
local function cksum(s)
  local r = rex.exec({ "cksum" }, { stdin = s })
  return r and r.ok and r.stdout:match("^(%d+)") or "0"
end

-- I like session labels in CAPS with spaces in the sidebar: "FULL STACK
-- EFFECT". The pickers still build a name the sluice way: "full-stack-effect",
-- "_claude". label_key folds every spelling of a name into one key, so a
-- session is found whatever its case, and whether it has spaces, hyphens or
-- underscores.
local function label_key(label)
  local key = (label or ""):lower():gsub("[%s%p]+", "_")
  return (key:gsub("^_", ""):gsub("_$", ""))
end

-- A sluice name as the sidebar shows it: "_claude" becomes "CLAUDE".
local function display_label(name)
  local label = name:gsub("[%s_%-]+", " "):gsub("^ ", ""):gsub(" $", ""):upper()
  return label ~= "" and label or name
end

-- Switch the app to the session named name. The label can be in either
-- spelling, see label_key. An exact match wins over a loose one. When no
-- session matches, create it first, in dir, running command if there is one.
local function open_session(name, dir, command)
  local r, err = rex.call("session.list")
  if r == nil then error(err, 0) end
  local id
  local key = label_key(name)
  for _, s in ipairs(r.sessions) do
    if s.label == name then id = s.session_id break end
    if id == nil and label_key(s.label) == key then id = s.session_id end
  end
  if id == nil then
    -- A command runs through a login shell, which skips ~/.zshrc, where
    -- ~/.local/bin (claude) joins PATH. interactive reads it, as `rex new
    -- --interactive` does, so the command finds what your terminals find.
    local s, serr = rex.call("session.create", {
      label = display_label(name),
      initial_windows = { { layout = { block = {
        flavor = "com.superlogical.terminal.shell",
        options = { cwd = dir, command = command, interactive = command ~= nil or nil },
      } } } },
    })
    if s == nil then error(serr, 0) end
    id = s.session_id or (s.session and s.session.session_id)
  end
  rex.client.queue("session.select", { session_id = id })
end

-- Show the palette. When no Rex app here can show it, run the fzf version
-- and return nil, as for a cancel.
local function pick(spec, fzf, ctx, args)
  local choice, why = rex.ui.pick(spec)
  if choice == nil and (why == "unsupported" or why == "failed") then fzf(ctx, args) end
  return choice
end

-- prefix+s: the projects from `sluice projects`, named the way
-- ~/.config/sluice/bin/sessionizer names them. open_session shows that name
-- in CAPS and finds it again in either spelling.
local function project_session_name(dir)
  local worktrees = home .. "/.worktrees/"
  local name
  if dir:sub(1, #worktrees) == worktrees then
    name = dir:sub(#worktrees + 1):gsub("[./:, ]", "_")
  else
    name = basename(dir):gsub("[.,: ]", "_")
  end
  -- A trailing +<digits> reads as a sluice window, and a leading dash as a flag.
  name = name:gsub("^(.+)%+(%d+)$", "%1_%2")
  name = name:gsub("^%-", "_")
  return name
end

local fzf_sessionizer = picker("sessionizer")
rex.action{
  name  = "sessionizer",
  title = "Open Project (sluice sessionizer)",
  run   = function(ctx, args)
    local items, seen = {}, {}
    local r = rex.exec({ sluice_bin, "projects" }, { timeout = 5 })
    if r and r.ok then
      for line in r.stdout:gmatch("[^\n]+") do
        local label, dir = line:match("^(.-)\t(.-)%s*$")
        if dir and dir ~= "" and not seen[dir] and #items < 2000 then
          seen[dir] = true
          items[#items + 1] = { id = dir, title = label, icon = "folder" }
        end
      end
    end
    if #items == 0 then return fzf_sessionizer(ctx, args) end
    local dir = pick({ title = "Open project", placeholder = "project", items = items },
      fzf_sessionizer, ctx, args)
    if dir then open_session(project_session_name(dir), dir) end
  end,
}

-- prefix+g / prefix+t: the focused repo's git worktrees as sessions, like
-- ~/.config/sluice/bin/worktree. A worktree opens its session. A branch with
-- no worktree gets one first. A typed name that matches nothing becomes a new
-- branch and worktree.

-- Under sluice, zmx names a session by its socket, and a socket path is at most
-- 104 bytes on macOS. The worktree script shortens long names to fit, so this
-- shortens them the same way, to keep one name in both.
local zmx_dir = os.getenv("ZMX_DIR") or ""
if zmx_dir == "" then
  local xdg = os.getenv("XDG_RUNTIME_DIR") or ""
  if xdg ~= "" then
    zmx_dir = xdg .. "/zmx"
  else
    local tmp = os.getenv("TMPDIR") or ""
    if tmp == "" then tmp = "/tmp" end
    local uid = rex.exec({ "id", "-u" })
    zmx_dir = tmp:gsub("/$", "") .. "/zmx-" .. (uid and uid.stdout:match("%d+") or "")
  end
end

local function worktree_session_name(repo_name, label)
  local name = (repo_name .. "/" .. label):gsub("[./:, ]", "_")
  name = name:gsub("^(.+)%+(%d+)$", "%1_%2")
  -- Three bytes stay free for a sluice window's +<k>.
  local max = math.max(104 - #zmx_dir - 2 - 3, 16)
  if #name > max then
    name = name:sub(1, max - 7) .. "-" .. string.format("%08x", tonumber(cksum(name))):sub(1, 6)
  end
  return name
end

local function git(dir, ...)
  return rex.exec({ "git", "-C", dir, ... }, { timeout = 30 })
end

-- Create the worktree at path, for a new branch when new is true. Raises
-- git's error, which the app shows, when that fails.
local function add_worktree(repo, path, branch, new)
  local r = new and git(repo, "worktree", "add", path, "-b", branch)
  if r and r.ok then return end
  local r2 = git(repo, "worktree", "add", path, branch)
  if r2 and r2.ok then return end
  error("failed to create worktree:\n" .. ((r and r.stderr) or "") .. ((r2 and r2.stderr) or ""), 0)
end

local fzf_worktree = picker("worktree")
rex.action{
  name  = "worktree",
  title = "Open Worktree (sluice worktree)",
  run   = function(ctx, args)
    local cwd = focused_dir() or home
    -- Each git call takes about 11 ms. They don't depend on each other, and
    -- all three answer the same from anywhere in the repo, so run them at once.
    local function start(...)
      return rex.exec.start({ "git", "-C", cwd, ... })
    end
    local h_top = start("rev-parse", "--show-toplevel")
    local h_list = start("worktree", "list", "--porcelain")
    local h_refs = start("for-each-ref", "--format=%(refname:short)", "refs/heads")
    local top = h_top and h_top:wait(30)
    local list = h_list and h_list:wait(30)
    local refs = h_refs and h_refs:wait(30)
    if not (top and top.ok) then error("worktree: not inside a git repository: " .. tilde(cwd), 0) end
    local repo = top.stdout:gsub("%s+$", "")
    local repo_name = basename(repo)
    local wt_base = home .. "/.worktrees/" .. repo_name

    -- Worktrees first, then the branches that have none.
    local items, branch_of, has_worktree = {}, {}, {}
    local path
    for line in ((list and list.stdout) or ""):gmatch("[^\n]+") do
      path = line:match("^worktree (.+)$") or path
      local ref = line:match("^branch (%S+)")
      local branch = ref and ref:gsub("refs/heads/", "", 1)
      if branch then has_worktree[branch] = true end
      -- A detached worktree has no branch: its directory name stands in.
      if line == "detached" and path then branch = "(detached " .. basename(path) .. ")" end
      if branch and path and #items < 2000 then
        branch_of[path] = branch
        items[#items + 1] = { id = "wt:" .. path, title = branch, subtitle = tilde(path), icon = "branch" }
      end
    end
    for b in ((refs and refs.stdout) or ""):gmatch("[^\n]+") do
      if not has_worktree[b] and #items < 2000 then
        items[#items + 1] = { id = "br:" .. b, title = b, subtitle = "create worktree", icon = "plus" }
      end
    end

    local choice = pick({ title = "Worktree: " .. repo_name, placeholder = "branch, or a new branch name",
      items = items, allow_other = true }, fzf_worktree, ctx, args)
    if choice == nil then return end

    local branch
    if type(choice) == "table" then
      branch = choice.text
      if branch == "" then return end
      path = wt_base .. "/" .. branch
      add_worktree(repo, path, branch, true)
    elseif choice:sub(1, 3) == "wt:" then
      path = choice:sub(4)
      branch = branch_of[path]
    else
      branch = choice:sub(4)
      path = wt_base .. "/" .. branch
      local exists = rex.exec({ "test", "-d", path })
      if not (exists and exists.ok) then add_worktree(repo, path, branch, false) end
    end

    local label = branch
    -- Detached worktrees can share a directory name (a/build, b/build): a short
    -- hash of the path keeps their sessions apart.
    if branch:sub(1, 10) == "(detached " then
      label = "detached-" .. basename(path) .. "-" .. cksum(path):sub(-4)
    end
    open_session(worktree_session_name(repo_name, label), path)
  end,
}

-- prefix+f: Rex's sessions, numbered in the order prefix+1..9 jumps to them,
-- like ~/.config/sluice/bin/rex-sessions. The palette shows no screen preview
-- and has no ctrl-x close. The fzf version has both.

-- What a pane runs and where, as rex-sessions shows it. Claude Code runs as a
-- binary named for its version (2.1.316), so it shows the name it was started by.
local function pane_program(proc)
  local fg = type(proc) == "table" and type(proc.foreground) == "table" and proc.foreground or nil
  local child = type(proc) == "table" and type(proc.child) == "table" and proc.child or nil
  local f = fg or child or {}
  local name = type(f.name) == "string" and f.name or ""
  if name:match("^[0-9][0-9.]*$") then
    name = ((type(f.argv0) == "string" and f.argv0 or name):gsub(".*/", ""))
  end
  local cwd = (fg and type(fg.cwd) == "string" and fg.cwd) or (child and type(child.cwd) == "string" and child.cwd) or ""
  return name, cwd
end

-- A long path cut to its last two folders. The palette cuts long text at the
-- end, which hides the part that tells sessions apart.
local function short_path(p)
  if #p <= 28 then return p end
  local tail = p:match("([^/]+/[^/]+)/*$")
  return tail and ("…/" .. tail) or p
end

local fzf_sessions = picker("rex-sessions")
rex.action{
  name  = "sessions",
  title = "Switch Session (sluice picker)",
  run   = function(ctx, args)
    -- Attaching lists the sessions and lets us read their panes.
    local r, err = rex.call("session.attach_all", { event_scope = "session" })
    if r == nil then error(err, 0) end
    local sessions = r.sessions
    table.sort(sessions, function(a, b) return a.session_id < b.session_id end)

    -- The session I am in always goes first: I want to see where I am before
    -- I look at where to go. The palette highlights the first row, so Enter
    -- alone stays put. I accept that.
    -- Items have no colour field (server schema: id, title, subtitle, icon,
    -- detail, selected), but macOS draws emoji in colour in any text. So it
    -- shows a star icon on the left and "🟢 current" on the right. Its title
    -- keeps the same shape as the others, prefix+1..9 number included.
    local items, current = {}, nil
    for i, s in ipairs(sessions) do
      local view = rex.call("session.view", { session_id = s.session_id }) or {}
      local windows = view.windows or {}
      local blk = windows[1] and windows[1].focused_block_id
      for _, w in ipairs(windows) do
        if w.window_id == view.active_window_id then blk = w.focused_block_id end
      end
      local proc = blk and rex.call("block.method", { session_id = s.session_id, block_id = blk, method = "process" })
      local program, cwd = pane_program(proc)
      local here = s.session_id == ctx.session_id
      local detail = {}
      if here then detail[#detail + 1] = "🟢 current" end
      if #windows > 1 then detail[#detail + 1] = #windows .. " tabs" end
      local label = (s.label or ""):gsub("%c", "_")
      local item = {
        id       = s.session_id,
        title    = (i <= 9 and (i .. "  ") or "") .. label,
        subtitle = ((program:gsub("%c", "_")) .. "  " .. (short_path(tilde(cwd)):gsub("%c", "_"))),
        detail   = #detail > 0 and table.concat(detail, " · ") or nil,
        icon     = here and "star" or "terminal",
      }
      if here then current = item else items[#items + 1] = item end
    end
    if current then table.insert(items, 1, current) end
    if #items == 0 then return end

    local id = pick({ title = "Switch session", placeholder = "session", items = items }, fzf_sessions, ctx, args)
    if id and id ~= ctx.session_id then rex.client.queue("session.select", { session_id = id }) end
  end,
}

-- The title the pane's program set. Claude Code puts its session name there
-- (its own topic, or what /rename set), and zsh puts the running command, like
-- "pnpm dev" or "nvim .". Empty when the pane has no title.
local function pane_title(session_id, block_id)
  local t = block_id and rex.call("block.method", {
    session_id = session_id, block_id = block_id, method = "title" })
  local s = type(t) == "table" and type(t.title) == "string" and t.title or ""
  return (s:gsub("%c", "_"))
end

-- prefix+w: this session's tabs, like tmux's prefix+w. Rex calls a tab a
-- window. Each row shows the focused pane's title, so four Claude tabs read as
-- four session names instead of four "claude". The program and folder go on
-- the second line. A tab I named with prefix+, shows that name first.
local function window_items(session_id)
  -- Attaching lets us read the session's view and its panes.
  local a, aerr = rex.call("session.attach_all", { event_scope = "session" })
  if a == nil then error(aerr, 0) end
  local view, err = rex.call("session.view", { session_id = session_id })
  if view == nil then error(err, 0) end
  local items = {}
  for i, w in ipairs(view.windows or {}) do
    local proc = w.focused_block_id and rex.call("block.method", {
      session_id = session_id, block_id = w.focused_block_id, method = "process" })
    local program, cwd = pane_program(proc)
    program = program:gsub("%c", "_")
    local title = pane_title(session_id, w.focused_block_id)
    local name = title ~= "" and title or program
    -- A tab nobody named is labelled "Window <8 hex digits>".
    local label = (w.label or ""):gsub("%c", "_")
    if label == "" or label:match("^Window %x%x%x%x%x%x%x%x$") then
      label = name ~= "" and name or label
    else
      label = label .. "  " .. name
    end
    local panes = 0
    for _, layer in ipairs(w.layers or {}) do panes = panes + #(layer.blocks or {}) end
    local detail = {}
    if panes > 1 then detail[#detail + 1] = panes .. " panes" end
    if w.window_id == view.active_window_id then detail[#detail + 1] = "current" end
    items[#items + 1] = {
      id       = w.window_id,
      title    = (i <= 9 and (i .. "  ") or "") .. (label:gsub("%c", "_")),
      subtitle = (program ~= "" and (program .. "  ") or "") .. (tilde(cwd):gsub("%c", "_")),
      detail   = #detail > 0 and table.concat(detail, " · ") or nil,
      icon     = "terminal",
    }
  end
  return items
end

rex.action{
  name  = "windows",
  title = "Switch Tab in This Session",
  run   = function(ctx, args)
    if ctx.session_id == nil then return end
    local items = window_items(ctx.session_id)
    if #items == 0 then return end
    local id, why = rex.ui.pick{ title = "Switch tab", placeholder = "tab", items = items }
    if id == nil then
      if why ~= "cancelled" and why ~= "timeout" then error("windows: " .. tostring(why), 0) end
      return
    end
    rex.client.queue("session.select", { session_id = ctx.session_id, window_id = id })
  end,
}

-- prefix+y: the Claude session for the focused pane's directory, like
-- ~/.config/sluice/bin/claude-here. Nothing to pick: the first press starts
-- claude there, and every later press goes back to it.
rex.action{
  name  = "claude_here",
  title = "This Directory's Claude (sluice claude-here)",
  run   = function(ctx, args)
    local dir = focused_dir() or home
    local slug = basename(dir):gsub("[./:, ]", "_")
    -- bash's ${hash: -6}, which is empty when hash is shorter than 6 digits.
    local hash = cksum(dir)
    hash = #hash >= 6 and hash:sub(-6) or ""
    local command = {}
    for word in (os.getenv("SLUICE_CLAUDE_CMD") or "claude"):gmatch("%S+") do
      command[#command + 1] = word
    end
    open_session("claude_" .. slug .. "_" .. hash, dir, command)
  end,
}

-- The fzf versions, in a floating layer, stay in the command palette.
rex.action{ name = "sessionizer_fzf", title = "Open Project in fzf (sluice sessionizer)", run = fzf_sessionizer }
rex.action{ name = "worktree_fzf", title = "Open Worktree in fzf (sluice worktree)", run = fzf_worktree }
rex.action{ name = "sessions_fzf", title = "Switch Session in fzf, with Previews (sluice picker)", run = fzf_sessions }

-- prefix+shift+l: jump to the next agent that needs you. Programs report status
-- with OSC 7501; Claude Code sends it on its own.
-- Blocked panes come first, then errors, then finished work. Pressing it again
-- moves to the next pane of the same rank, across every session.
local attention = { blocked = 1, error = 2, done = 3 }

rex.action{
  name  = "next_attention",
  title = "Go to Next Agent That Needs You",
  run   = function(ctx, args)
    -- Attaching lists the sessions and lets us read and focus their blocks.
    local r, err = rex.call("session.attach_all", { event_scope = "session" })
    if r == nil then error(err, 0) end
    local sessions = r.sessions
    table.sort(sessions, function(a, b) return a.session_id < b.session_id end)

    local hits = {}
    for _, s in ipairs(sessions) do
      local lb = rex.call("session.list_blocks", { session_id = s.session_id })
      for _, blk in ipairs((lb and lb.blocks) or {}) do
        if blk.creator_name == "com.superlogical.terminal" and blk.window_id then
          local st = rex.call("block.method", {
            session_id = s.session_id, block_id = blk.block_id, method = "program_status",
          })
          local best
          for _, rec in ipairs((st and st.records) or {}) do
            local rank = attention[rec.state]
            if rank and (best == nil or rank < best) then best = rank end
          end
          if best then
            hits[#hits + 1] = {
              rank = best, session_id = s.session_id,
              window_id = blk.window_id, block_id = blk.block_id,
            }
          end
        end
      end
    end
    if #hits == 0 then return end

    -- Keep only the most urgent rank, in session order.
    local top = hits[1].rank
    for _, h in ipairs(hits) do if h.rank < top then top = h.rank end end
    local group = {}
    for _, h in ipairs(hits) do if h.rank == top then group[#group + 1] = h end end

    -- Step past the focused pane so repeated presses cycle through the group.
    local pick = group[1]
    for i, h in ipairs(group) do
      if h.block_id == ctx.block_id then pick = group[i % #group + 1] end
    end

    local _, ferr = rex.call("session.focus_block", { session_id = pick.session_id, block_id = pick.block_id })
    if ferr ~= nil then error(ferr, 0) end
    rex.client.queue("session.select", { session_id = pick.session_id, window_id = pick.window_id })
  end,
}

-- Event script (events.lua): a macOS notification when a pane starts a local
-- server. Runs as its own `rex do --all` process; each load replaces the
-- running copy, so there is only ever one. Added 2026-12-04.
rex.exec.start({ os.getenv("HOME") .. "/.config/rex/bin/rex-events" }, { detach = true })

-- Two settings on keys. Rex keeps its look in the app's preferences, not in
-- this file, so each action reads the current value with `defaults read` and
-- asks the app to set the other one. Both have titles, so they also show in
-- the command palette if I forget the key.
local function pref(key)
  local r = rex.exec({ "defaults", "read", "com.superlogical.rex", key }, { timeout = 2 })
  return r and r.stdout and r.stdout:gsub("%s+$", "") or ""
end

-- pane_headers_toggle, on prefix+h: the title bar above each pane is either
-- always shown, to see which pane is which, or shown only under the pointer,
-- for a cleaner window. This flips between the two.
rex.action{
  name  = "pane_headers_toggle",
  title = "Toggle Pane Headers (Always / On Hover)",
  run   = function(ctx, args)
    local now = pref("Workspace.paneHeaderVisibility")
    local value = (now == "onHover") and "always_show" or "on_hover"
    rex.client.queue("client.setting.interface.panes.headers", { value = value })
  end,
}

-- theme_next, on prefix+T: step the dark theme through my own themes, in
-- this order, and wrap around. The theme files are in themes/. Rex gives a
-- theme its ID when it is imported, so the IDs below are from my machine:
-- import the files and put your own IDs here (see the README).
local my_themes = {
  "custom-07DFE350-01B9-4C63-999E-52FE1B764ED1",  -- Night Owl Dim (bg #01101e, since 2026-12-07)
  -- Original Night Owl, bg #011627: custom-A37F61C8-69C5-4478-AD0F-DB3280232D29
  -- Swap the ID above to go back. Colours also saved in themes/Night Owl Original.
  "custom-4435B1A8-1F25-48E6-A095-BC1C24C33837",  -- Indigo Hour
  "custom-1865CCE9-1142-4702-BB6E-E81A1F136538",  -- Spruce Night
  "custom-EE359D47-49C9-45EA-9A97-65361EC777CB",  -- Cobalt Deep
}
rex.action{
  name  = "theme_next",
  title = "Next Custom Dark Theme",
  run   = function(ctx, args)
    local now = pref("Workspace.darkThemeID")
    local nxt = my_themes[1]
    for i, id in ipairs(my_themes) do
      if id == now then nxt = my_themes[i % #my_themes + 1] end
    end
    rex.client.queue("client.setting.themes.dark.palette", { value = nxt })
  end,
}

-- 4. Prefix keys ----------------------------------------------------------------
-- From here on, almost every key is "press ctrl+a, let go, press the key".
-- ctrl+a is my prefix in sluice, and was in tmux before that, so these are
-- the moves I already know. A capital letter in a comment means shift: prefix+T
-- is ctrl+a, then shift+t.
--
-- A few keys in this section have no prefix. They are here because they
-- belong with the prefix key that does the same thing.

-- Resize mode -------------------------------------------------------------------
-- prefix+r turns on a mode where plain keys resize the focused pane. I can
-- then tap a key a few times instead of pressing the prefix before each tap.
--
--   h j k l, or the arrows   resize the pane that way, one small step
--   shift + the same key     a bigger step
--   =                        give every pane the same size
--   enter or escape          leave the mode
--
-- The mode is exclusive: while it is on, no other key reaches the terminal.
-- A stray key press can't type into a program by accident.
rex.mode("resize", { exclusive = true })
rex.bind("ctrl+a>r", "client.mode.enter", { name = "resize" })
for key, dir in pairs({ h = "left", j = "down", k = "up", l = "right",
                        left = "left", down = "down", up = "up", right = "right" }) do
  rex.bind("resize/" .. key, "pane.resize", { direction = dir })
  rex.bind("resize/shift+" .. key, "pane.resize", { direction = dir, amount = 15 })
end
rex.bind("resize/=", "pane.balance")
rex.bind("resize/enter", "client.mode.exit")

-- Move mode ---------------------------------------------------------------------
-- prefix+m turns on a mode where plain keys move the focused pane around the
-- tab, the same way prefix+r resizes it. I'd rather keep my fingers on h j k l
-- than reach for the arrows, and prefix+shift+h/j/k/l were already taken.
--
--   h j k l, or the arrows   move the pane to that side
--   enter or escape          leave the mode
--
-- Exclusive, like resize mode, so a stray key can't type into a program.
rex.mode("move", { exclusive = true })
rex.bind("ctrl+a>m", "client.mode.enter", { name = "move" })
for key, dir in pairs({ h = "left", j = "down", k = "up", l = "right",
                        left = "left", down = "down", up = "up", right = "right" }) do
  rex.bind("move/" .. key, "pane.move", { direction = dir })
end
rex.bind("move/enter", "client.mode.exit")

-- Projects and sessions -----------------------------------------------------------

-- prefix+s: pick a project folder and open it as a session. A project that
-- already has a session is not opened twice: I land on the one that exists.
-- The list comes from `sluice projects`. Action: sessionizer.
rex.bind("ctrl+a>s", "sessionizer")

-- prefix+g and prefix+t: pick a git worktree of the repo I am in and open it
-- as a session. Picking a branch that has no worktree creates the worktree
-- first. Typing a name that matches nothing creates the branch as well.
-- g is for git. t is left from an older setup of mine and my hand still
-- reaches for it, so both stay. Action: worktree.
rex.bind("ctrl+a>g", "worktree")
rex.bind("ctrl+a>t", "worktree")

-- prefix+y: go to the Claude Code session of the folder I am in. The first
-- press starts Claude there. Every later press takes me back to that same
-- Claude, from anywhere. Action: claude_here.
rex.bind("ctrl+a>y", "claude_here")

-- prefix+f: list every session and go to the one I pick. The session I am in
-- is the first row, with a star. Each row shows what the session runs and in
-- which folder. Action: sessions.
rex.bind("ctrl+a>f", "sessions")

-- prefix+1 to prefix+9: go straight to a session by number. The numbers are
-- the ones the prefix+f list shows. Action: session_jump.
for i = 1, 9 do
  rex.bind("ctrl+a>" .. i, "session_jump", { index = i })
end

-- prefix+J and prefix+K: next and previous session, in the order of the list.
rex.bind("ctrl+a>shift+j", "session.next")
rex.bind("ctrl+a>shift+k", "session.previous")

-- cmd+shift+j and cmd+shift+k: the same two, without the prefix. This is the
-- pair I use most. One chord is one step, so I can walk through sessions as
-- fast as I can press. It mirrors cmd+j / cmd+k from section 2: plain moves
-- between panes, shift moves between sessions. A cmd chord bound here never
-- reaches nvim or Claude Code, so it can't clash with their own keys. No Rex
-- default, macOS shortcut or Karabiner rule of mine uses these two.
rex.bind("cmd+shift+j", "session.next")
rex.bind("cmd+shift+k", "session.previous")

-- cmd+shift+n: next session as well. N sits right below J, and I hit it by
-- mistake when I reach for cmd+shift+j. It used to be Rex's New Window. Since
-- Rex 1.0.1-preview.2 for Mac a new window shows the session I am already
-- in, and when I closed that window the session ended with it. So the slip
-- now does what I meant, and New Window moves behind the prefix, on prefix+N.
rex.bind("cmd+shift+n", "session.next")
rex.bind("ctrl+a>shift+n", "client.window.new")

-- prefix+0: go back to where I was before. It follows my focus history
-- across panes, tabs and sessions, and each press goes one step further
-- back. This is Rex's Navigate Back. session.previous is a different thing:
-- it only walks the session list in order.
rex.bind("ctrl+a>0", "client.navigate.back")

-- prefix+L: jump to the next agent that needs me. A pane that is blocked on
-- a question comes first, then one that hit an error, then one that
-- finished. Press again for the next pane of the same kind, in any session.
-- Action: next_attention.
rex.bind("ctrl+a>shift+l", "next_attention")

-- Sidebar ---------------------------------------------------------------------------

-- prefix+b: show or hide the sidebar, the list of sessions and their tabs.
rex.bind("ctrl+a>b", "client.sidebar.toggle")

-- prefix+u: show or hide Activity in the sidebar: every agent that is
-- running, in any session, with its state.
rex.bind("ctrl+a>u", "client.sidebar.activity.toggle")

-- Tabs --------------------------------------------------------------------------------
-- A tab in Rex is what tmux and sluice call a window, so the tmux window keys
-- are tab keys here.

-- prefix+c: new tab in this session. Same as cmd+t in section 2.
rex.bind("ctrl+a>c", "client.tab.new")

-- prefix+w: list this session's tabs and go to the one I pick. Each tab shows
-- its pane's title, so a Claude tab shows its session name. Action: windows.
rex.bind("ctrl+a>w", "windows")

-- prefix+,: rename this tab. Same key as tmux rename-window. prefix+r was
-- already resize mode, so the tmux key it is. Rex asks for the new name.
rex.bind("ctrl+a>,", "client.tab.rename")

-- prefix+n and prefix+p: next and previous tab of THIS session. At the last
-- tab it wraps to the first, like tmux next-window.
--
-- Rex has its own next-tab action, but with the tab list in a sidebar it
-- walks the whole sidebar: past the last tab of one session it moves into
-- the next session. I measured that on 2026-12-07. I want these keys to
-- stay inside the session, so tab_step finds the tab that holds the focused
-- pane and picks its neighbour itself.
rex.action{
  name  = "tab_step",
  title = "Next or Previous Tab in This Session",
  args  = { step = "integer" },
  run   = function(ctx, args)
    if ctx.session_id == nil then return end
    local a, aerr = rex.call("session.attach_all", { event_scope = "session" })
    if a == nil then error(aerr, 0) end
    local view, err = rex.call("session.view", { session_id = ctx.session_id })
    if view == nil then error(err, 0) end
    local windows = view.windows or {}
    if #windows < 2 then return end
    -- The tab you are in is the one that holds the focused pane. The server's
    -- active_window_id is only the fallback: with the toolbar on the side it
    -- did not follow session.select, and every step landed on the same tab.
    local at
    for i, w in ipairs(windows) do
      for _, layer in ipairs(w.layers or {}) do
        for _, b in ipairs(layer.blocks or {}) do
          if b.block_id == ctx.block_id then at = i end
        end
      end
    end
    if at == nil then
      for i, w in ipairs(windows) do
        if w.window_id == view.active_window_id then at = i end
      end
    end
    local to = windows[((at or 1) - 1 + args.step) % #windows + 1]
    rex.client.queue("session.select", { session_id = ctx.session_id, window_id = to.window_id })
  end,
}
rex.bind("ctrl+a>n", "tab_step", { step = 1 })
rex.bind("ctrl+a>p", "tab_step", { step = -1 })

-- prefix+shift+1 to prefix+shift+9: go to a tab by its number.
for i = 1, 9 do
  rex.bind("ctrl+a>shift+" .. i, "client.tab.goto", { index = i })
end

-- Panes -------------------------------------------------------------------------------

-- ctrl+- and ctrl+=: split below and split right. No prefix. In tmux these
-- were prefix+- and prefix+_. ctrl+_ stays unbound on purpose: it is undo in
-- Claude Code and in zsh.
rex.bind("ctrl+-", "pane.split", { direction = "down" })
rex.bind("ctrl+=", "pane.split", { direction = "right" })

-- prefix+shift+arrow: swap the focused pane with its neighbour on that side.
-- One move per prefix. For several moves in a row, or h j k l, use prefix+m.
for _, dir in ipairs({ "left", "down", "up", "right" }) do
  rex.bind("ctrl+a>shift+" .. dir, "pane.move", { direction = dir })
end

-- prefix+x: close the focused pane.
rex.bind("ctrl+a>x", "pane.close")

-- prefix+z: zoom the focused pane to fill the tab, and back. Same as
-- cmd+shift+enter in section 2.
rex.bind("ctrl+a>z", "pane.zoom")

-- Look ---------------------------------------------------------------------------------

-- prefix+h: pane title bars always shown, or only under the pointer.
-- Action: pane_headers_toggle.
rex.bind("ctrl+a>h", "pane_headers_toggle")

-- prefix+T: switch to the next of my dark themes. Action: theme_next.
rex.bind("ctrl+a>shift+t", "theme_next")

-- App -----------------------------------------------------------------------------------

-- prefix+d: close the app window. In sluice and tmux this key detaches and
-- leaves everything running. Rex has no detach. Closing a window can end
-- the session it shows, as the cmd+shift+n note above says, so I treat this
-- key as "close", not as "detach".
rex.bind("ctrl+a>d", "client.window.close")

-- prefix+S: open Rex's Settings window. Same as cmd+, in section 2.
rex.bind("ctrl+a>shift+s", "client.settings")

-- prefix+?: open the command palette. It lists every action by name, mine
-- included, so it is where I look when I forget a key.
rex.bind("ctrl+a>shift+/", "client.palette.toggle")

-- prefix, then ctrl+a again: send a real ctrl+a to the program in the pane.
-- The prefix takes the first one, so this is how I still jump to the start
-- of the line in the shell.
rex.bind("ctrl+a>ctrl+a", "pane.send_key", { key = "ctrl+a" })
