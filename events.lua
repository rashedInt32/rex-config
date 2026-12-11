-- Rex event script: runs all the time as `rex do events.lua --all`.
-- Started by ~/.config/rex/bin/rex-events, which init.lua calls at load.
--
-- 1. Port alerts: when a program in a terminal starts listening on a TCP
--    port, show one macOS notification with its URL. Ports that were already
--    open when this script started are skipped, and so are ports held by
--    anything running under Claude Code or Neovim (MCP Chrome, LSPs) and by
--    Chrome itself.
-- 2. Folder labels (OFF, see LABEL_PANES): label each pane with its git repo
--    or folder name when the shell changes directory. A custom pane label
--    most likely replaces the program name in the pane header and tab, so it
--    stays off until that is checked.
--
-- A handler error is printed to the log and the script keeps running.

local LABEL_PANES = false
local COOLDOWN    = 120   -- seconds before the same pane and port alert again
local SKIP_UNDER  = { claude = true, nvim = true }   -- ancestors to skip
local SKIP_NAME   = { "chrome", "chromium" }         -- process names to skip

local function basename(path) return (path:gsub("/+$", ""):match("([^/]+)$")) or path end

-- Port alerts ------------------------------------------------------------------

local open_ports = {}   -- block_id -> { [port] = true }, the last list seen
local alerted_at = {}   -- "block_id:port" -> os.time() of the last alert

local function port_set(ports)
  local set = {}
  for _, p in ipairs(ports or {}) do
    if p.protocol == nil or p.protocol == "tcp" then set[p.port] = p end
  end
  return set
end

-- Every terminal's current ports count as already seen.
local function snapshot()
  local list = rex.call("session.list")
  for _, s in ipairs((list and list.sessions) or {}) do
    local view = rex.call("session.view", { session_id = s.session_id })
    for _, w in ipairs((view and view.windows) or {}) do
      for _, layer in ipairs(w.layers or {}) do
        for _, b in ipairs(layer.blocks or {}) do
          if b.creator_name == "com.superlogical.terminal" then
            local r = rex.call("block.method", {
              session_id = s.session_id, block_id = b.block_id, method = "ports",
            })
            open_ports[b.block_id] = port_set(r and r.ports)
          end
        end
      end
    end
  end
end

-- One ps call gives every process's parent and name.
local function process_table()
  local r = rex.exec({ "/bin/ps", "-A", "-o", "pid=,ppid=,comm=" })
  local procs = {}
  for line in ((r and r.stdout) or ""):gmatch("[^\n]+") do
    local pid, ppid, comm = line:match("^%s*(%d+)%s+(%d+)%s+(.-)%s*$")
    if pid then procs[tonumber(pid)] = { ppid = tonumber(ppid), name = basename(comm) } end
  end
  return procs
end

local function is_noise(pid, procs)
  local seen = 0
  while pid and pid > 1 and seen < 64 do
    local p = procs[pid]
    if p == nil then return false end
    local name = p.name:lower()
    if SKIP_UNDER[name] then return true end
    for _, bad in ipairs(SKIP_NAME) do
      if name:find(bad, 1, true) then return true end
    end
    pid, seen = p.ppid, seen + 1
  end
  return false
end

local function url_for(p)
  local host = p.address
  if host == nil or host == "" or host == "0.0.0.0" or host == "::" or host == "*"
     or host == "127.0.0.1" or host == "::1" then
    host = "localhost"
  elseif host:find(":", 1, true) then
    host = "[" .. host .. "]"
  end
  return "http://" .. host .. ":" .. p.port
end

-- Text goes in as arguments, so no name or folder can break the AppleScript.
local function notify(title, body)
  print(os.date("%H:%M:%S") .. " alert: " .. title .. " | " .. body)
  local r, err = rex.exec({ "/usr/bin/osascript",
    "-e", "on run argv",
    "-e", "display notification (item 2 of argv) with title (item 1 of argv)",
    "-e", "end run",
    title, body }, { timeout = 10 })
  if r == nil or not r.ok then print("  notify failed: " .. tostring(err or r.stderr)) end
end

rex.on("terminal.ports_changed", function(ctx, ev)
  local now_set  = port_set(ev.ports)
  local before   = open_ports[ctx.block_id] or {}
  open_ports[ctx.block_id] = now_set

  local fresh = {}
  for port, p in pairs(now_set) do
    local key = ctx.block_id .. ":" .. port
    if not before[port] and os.time() - (alerted_at[key] or 0) >= COOLDOWN then
      fresh[#fresh + 1] = p
    end
  end
  if #fresh == 0 then return end

  local procs = process_table()
  local where = {}
  for _, pr in ipairs(ev.processes or {}) do where[pr.pid] = pr end
  local view = rex.session.view{}
  local session = (view and view.label) or "Rex"

  for _, p in ipairs(fresh) do
    if not is_noise(p.pid, procs) then
      alerted_at[ctx.block_id .. ":" .. p.port] = os.time()
      local pr = where[p.pid] or {}
      local folder = pr.cwd and basename(pr.cwd) or "?"
      notify(url_for(p) .. " is up", folder .. " · " .. session)
    end
  end
end)

rex.on("block_closed", function(ctx, ev)
  open_ports[ev.block_id] = nil
end)

-- Folder labels ------------------------------------------------------------------

local last_label = {}   -- block_id -> label, to skip repeat calls

-- file://host/Users/me/src%20x -> /Users/me/src x
local function url_path(url)
  local path = url:match("^file://[^/]*(/.*)$")
  return path and (path:gsub("%%(%x%x)", function(h) return string.char(tonumber(h, 16)) end))
end

-- The nearest folder with a .git entry, or the folder itself.
local function repo_name(dir)
  local d = dir
  while d and d ~= "" and d ~= "/" do
    local f = io.open(d .. "/.git", "r")
    if f then f:close() return basename(d) end
    d = d:match("^(.*)/[^/]*$")
  end
  return basename(dir)
end

if LABEL_PANES then
  rex.on("terminal.pwd_changed", function(ctx, ev)
    local dir = ev.pwd and url_path(ev.pwd)
    if dir == nil then return end
    local label = repo_name(dir)
    if last_label[ctx.block_id] == label then return end
    last_label[ctx.block_id] = label
    rex.session.set_block_label{ block_id = ctx.block_id, label = label }
  end)
end

-- session.view needs the --all attach, which happens after this file's top
-- level, so take the snapshot from a timer.
rex.after(0, snapshot)
