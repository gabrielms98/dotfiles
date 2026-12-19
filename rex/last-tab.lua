-- Remembers each session's previously active tab for <C-b>l (last_tab in
-- init.lua). init.lua never receives events, so this runs on its own:
--   rex do ~/.config/rex/last-tab.lua --all   (kept alive by a LaunchAgent)
local dir = os.getenv("HOME") .. "/.local/state/rex/last-tab"
rex.exec({ "mkdir", "-p", dir })

local current = {}
rex.on("active_window_changed", function(_, ev)
  local s = ev.session_id
  if current[s] and current[s] ~= ev.window_id then
    local f = assert(io.open(dir .. "/" .. s, "w"))
    f:write(current[s])
    f:close()
  end
  current[s] = ev.window_id
end)
