-- Migrated from tmux (~/.config/tmux/tmux.conf). Prefix: ctrl+b.

-- Pass the prefix through to programs that use it themselves.
rex.bind("ctrl+b>ctrl+b", "pane.send_key", { key = "ctrl+b" })

-- tmux.conf:47
rex.bind("ctrl+b>shift+r", "client.config.reload")
-- tmux.conf:50-52
rex.bind("ctrl+b>shift+\\", "pane.split", { direction = "right" })
rex.bind("ctrl+b>-", "pane.split", { direction = "down" })
rex.bind("ctrl+b>c", "client.tab.new")
-- tmux.conf:55-58
rex.bind("ctrl+b>up", "pane.focus", { direction = "up" })
rex.bind("ctrl+b>down", "pane.focus", { direction = "down" })
rex.bind("ctrl+b>left", "pane.focus", { direction = "left" })
rex.bind("ctrl+b>right", "pane.focus", { direction = "right" })
-- tmux.conf:79-80
rex.bind("ctrl+b>b", "pane.move_to_new_tab")
rex.bind("ctrl+b>shift+2", "session.switch")

-- tmux.conf:61-64 (bind -r): plain sequences, plus a repeat mode.
rex.bind("ctrl+b>shift+h", "pane.resize", { amount = 5, direction = "left" })
rex.bind("ctrl+b>shift+j", "pane.resize", { amount = 5, direction = "down" })
rex.bind("ctrl+b>shift+k", "pane.resize", { amount = 5, direction = "up" })
rex.bind("ctrl+b>shift+l", "pane.resize", { amount = 5, direction = "right" })

rex.mode("repeat", { exclusive = true })
rex.bind("ctrl+b>r", "client.mode.enter", { name = "repeat" })
rex.bind("repeat/enter", "client.mode.exit")
rex.bind("repeat/escape", "client.mode.exit")
rex.bind("repeat/shift+h", "pane.resize", { amount = 5, direction = "left" })
rex.bind("repeat/shift+j", "pane.resize", { amount = 5, direction = "down" })
rex.bind("repeat/shift+k", "pane.resize", { amount = 5, direction = "up" })
rex.bind("repeat/shift+l", "pane.resize", { amount = 5, direction = "right" })

-- tmux defaults (not in tmux.conf, so the migration skipped them)
-- client.tab.goto counts tabs across every session; go to the Nth tab of
-- this session instead.
rex.action({
  name = "goto_session_tab",
  title = "Go to Tab in Session",
  args = { index = "integer" },
  run = function(ctx, args)
    local view = assert(rex.session.view({}))
    local w = view.windows[args.index]
    if w then rex.client.queue("session.select", { session_id = ctx.session_id, window_id = w.window_id }) end
  end,
})
for i = 1, 9 do
  rex.bind("ctrl+b>" .. i, "goto_session_tab", { index = i })
end
rex.bind("ctrl+b>n", "client.tab.next")
rex.bind("ctrl+b>p", "client.tab.previous")
-- tmux last-window: toggle with the previously active tab of this session,
-- as recorded by last-tab.lua.
rex.action({
  name = "last_tab",
  title = "Last Tab",
  run = function(ctx)
    local f = io.open(os.getenv("HOME") .. "/.local/state/rex/last-tab/" .. ctx.session_id)
    local win = f and f:read("*a")
    if f then f:close() end
    if not (win and win ~= "" and rex.session.focus_window({ window_id = win })) then
      -- Nothing recorded (or that tab closed): previous tab of this session.
      -- Never client.navigate.back, whose history crosses sessions.
      local view = assert(rex.session.view({}))
      local windows = view.windows
      for i, w in ipairs(windows) do
        if w.window_id == view.active_window_id then
          win = windows[(i - 2) % #windows + 1].window_id
        end
      end
    end
    if win then rex.client.queue("session.select", { session_id = ctx.session_id, window_id = win }) end
  end,
})
rex.bind("ctrl+b>l", "last_tab")
rex.bind("ctrl+b>z", "pane.zoom")
rex.bind("ctrl+b>x", "pane.close")
rex.bind("ctrl+b>,", "client.tab.rename")
rex.bind("ctrl+b>shift+4", "session.rename") -- $
rex.bind("ctrl+b>shift+,", "client.tab.move.backward") -- <
rex.bind("ctrl+b>shift+.", "client.tab.move.forward") -- >
rex.bind("ctrl+b>f", "session.switch") -- was sessionx
rex.bind("ctrl+b>[", "pane.copy_mode.enter") -- copy mode (built-in vi keys: ctrl+d/u, v, y, /, q)
