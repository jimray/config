-- Rex config, migrated from tmux (~/.tmux.conf) and iTerm2.
-- Ghostty's config.ghostty is empty, so nothing comes from Ghostty.

-- tmux (prefix ctrl+d)
rex.bind("ctrl+d>ctrl+d", "pane.send_key", { key = "ctrl+d" }) -- ~/.tmux.conf:96
rex.bind("ctrl+d>\\", "pane.split", { direction = "right" })     -- ~/.tmux.conf:101
rex.bind("ctrl+d>-", "pane.split", { direction = "down" })       -- ~/.tmux.conf:102
rex.bind("ctrl+d>c", "client.tab.new")                           -- ~/.tmux.conf:119
rex.bind("ctrl+d>s", "session.switch")                           -- ~/.tmux.conf:123
rex.bind("ctrl+d>shift+r", "client.config.reload")               -- ~/.tmux.conf:129
rex.bind("ctrl+d>[", "pane.copy_mode.enter")                     -- tmux default: prefix [ = copy-mode

-- tmux defaults (not in ~/.tmux.conf): prefix M-arrow = resize-pane by 5,
-- repeatable. Rex has no timed repeat, so ctrl+d>alt+arrow resizes once and
-- enters the "resize" mode. In it, arrows or alt+arrows keep resizing;
-- esc or enter leaves. Exclusive: other keys do nothing while it is active.
local RESIZE_STEP = 5

rex.action{
  name  = "resize_and_repeat",
  title = "Resize Pane and Enter Resize Mode",
  args  = { direction = "string" },
  run   = function(ctx, args)
    rex.client.queue("pane.resize", { direction = args.direction, amount = RESIZE_STEP })
    rex.client.queue("client.mode.enter", { name = "resize" })
  end,
}

rex.mode("resize", { exclusive = true })
for _, dir in ipairs({ "left", "right", "up", "down" }) do
  rex.bind("ctrl+d>alt+" .. dir, "resize_and_repeat", { direction = dir })
  rex.bind("resize/" .. dir, "pane.resize", { direction = dir, amount = RESIZE_STEP })
  rex.bind("resize/alt+" .. dir, "pane.resize", { direction = dir, amount = RESIZE_STEP })
end
rex.bind("resize/esc", "client.mode.exit")
rex.bind("resize/enter", "client.mode.exit")

-- vim-tmux-navigator (tmux plugin): ctrl+h/j/k/l move focus between panes,
-- but go to the program when vim (or fzf) runs in the pane, so vim's own
-- ctrl+h/j/k/l split navigation still works. Same check as the plugin's
-- is_vim: the program name matches ^g?(view|l?n?vim?x?|fzf)(diff)?$.
local function is_vim(name)
  if not name then return false end
  name = name:match("([^/]+)$") or name
  local s = name:gsub("^g", ""):gsub("diff$", "")
  return s == "view" or s == "fzf" or s:match("^l?n?vim?x?$") ~= nil
end

local function vim_in_pane(block_id)
  local p = rex.block.call("com.superlogical.terminal", "process", { block_id = block_id })
  local fg = p and p.foreground
  return fg ~= nil and (is_vim(fg.name) or is_vim(fg.argv0) or is_vim(fg.path))
end

rex.action{
  name  = "vim_navigate",
  title = "Navigate Panes (vim-aware)",
  args  = { direction = "string", key = "string" },
  run   = function(ctx, args)
    if ctx.block_id and vim_in_pane(ctx.block_id) then
      rex.client.queue("pane.send_key", { key = args.key })
    else
      rex.client.queue("pane.focus", { direction = args.direction })
    end
  end,
}

-- The vim half: when vim is at its own edge, nvim runs
-- `rex do pane_edge direction=<dir>` (see ~/.config/nvim/init.vim), the way
-- vim-tmux-navigator runs `tmux select-pane` under tmux.
rex.action{
  name  = "pane_edge",
  title = "Focus Pane from Vim Edge",
  args  = { direction = "string" },
  run   = function(ctx, args)
    local _, err = rex.call("session.focus_direction", {
      session_id = ctx.session_id,
      direction  = args.direction,
    })
    if err ~= nil then error(err, 0) end
  end,
}

rex.bind("ctrl+h", "vim_navigate", { direction = "left",  key = "ctrl+h" })
rex.bind("ctrl+j", "vim_navigate", { direction = "down",  key = "ctrl+j" })
rex.bind("ctrl+k", "vim_navigate", { direction = "up",    key = "ctrl+k" })
rex.bind("ctrl+l", "vim_navigate", { direction = "right", key = "ctrl+l" })

-- iTerm2 GlobalKeyMap 0xd-0x20000: shift+enter sends text "\n" (line feed, ctrl+j)
rex.bind("shift+enter", "pane.send_key", { key = "ctrl+j" })
