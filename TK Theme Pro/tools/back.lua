-- @noindex
-- TK Theme Pro: "Back to normal REAPER" (Settings, Workspace). Switches off all that Pro has on outside
-- the theme itself, and only that: what you set in REAPER yourself stays as it is. It works with another
-- theme loaded too, for who has switched already.
-- B.new(e): e = the settings window's own { PAL, TOOLS, ARR, KEYS, bar_open, bar_quit, tcp_ours, tcp_off }
local r = reaper
local B = {}

function B.new(e)
  local PAL, TOOLS, ARR, KEYS = e.PAL, e.TOOLS, e.ARR, e.KEYS
  local M = {}
  local errors
  local function said(ok, why) if ok == false then errors[#errors + 1] = why or "Something could not be switched off." end end
  local function menu_hidden() return r.TK_IsMainMenuVisible ~= nil and r.TK_SetMainMenuVisible ~= nil and not r.TK_IsMainMenuVisible() end

  -- in this order. label: for the question; is(): it is on; off()
  local PARTS = {
    { label = "Studio Pro layout: back to your own", is = TOOLS.layout_kept, off = function() TOOLS.layout(true) end },
    { label = "Arrangement as in Studio Pro, and the strips", is = ARR.changed, off = function() said(ARR.undo()) end },
    { label = "Studio Pro's shortcuts", is = function() return KEYS.wanted() or PAL.at_start("keys") end,
      off = function() KEYS.set_on(false) said(PAL.set_at_start(false, "keys")) end },
    { label = "Inserts and sends in the track panel", is = e.tcp_ours, off = e.tcp_off },
    { label = "REAPER's menu bar is hidden: shown again", is = menu_hidden, off = function() r.TK_SetMainMenuVisible(true) end },
    { label = "What starts with REAPER", is = function() return PAL.at_start("watch") or PAL.at_start("bar") or PAL.at_start("start") end,
      off = function() for _, k in ipairs({ "watch", "bar", "start" }) do said(PAL.set_at_start(false, k)) end end },
    { label = "Tool bar", is = function() return e.bar_open() or TOOLS.linked() end, off = function() end },     -- close_bar
  }

  -- what is on now, as labels
  function M.list()
    local t = {}
    for _, p in ipairs(PARTS) do if p.is() then t[#t + 1] = p.label end end
    return t
  end

  -- The tool bar is always asked to close, whether it seems open or not: while a message box is there, or
  -- REAPER is busy, it stands still and looks closed. Then a look whether it did, for 1.5 seconds at least
  -- (one that was just started has to report first). It puts the mouse back itself when it closes
  local function close_bar(done)
    local from = r.time_precise()
    e.bar_quit()
    local function look()
      local t = r.time_precise() - from
      if e.bar_open() then
        if t < 5 then e.bar_quit() return r.defer(look) end
        errors[#errors + 1] = "The tool bar did not close."
      elseif t < 1.5 then return r.defer(look)
      elseif TOOLS.linked() then TOOLS.link(false) end                -- left behind by one that crashed
      done(errors)
    end
    r.defer(look)
  end

  -- done(errors): when all of it is off. The layout goes back in steps of its own and needs the tool
  -- bar for that, so the rest waits until it is there (and no longer than 20 seconds)
  function M.run(done)
    errors = {}
    local layout, from = PARTS[1], r.time_precise()
    local function rest()
      if layout.is() then
        if r.time_precise() < from + 20 then return r.defer(rest) end
        errors[#errors + 1] = "Your own layout did not come back."
      end
      for i = 2, #PARTS do if PARTS[i].is() then PARTS[i].off() end end
      close_bar(done)
    end
    local function start()                        -- a moment first: the tool bar stood still during the question
      if r.time_precise() < from + 0.4 then return r.defer(start) end
      if layout.is() then layout.off() end
      rest()
    end
    start()
  end
  return M
end

return B
