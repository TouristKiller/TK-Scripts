-- TK Theme Bit - Controller knobs: eight fixed knobs for a hardware controller that follow the remote
-- control page you work on in the Devices panel (TK_Theme_Bit_Devices_Panel.lua loads this file).
--
-- One small JSFX, "TK Bit Controller", sits in REAPER's Monitoring FX: that chain is the same in every
-- project, so MIDI learn, OSC learn or ReaLearn is set up once. It changes no sound. Its parameters 1 to 8
-- are the knobs, 9 to 12 step through the pages and the devices.
--
-- Both ways, through gmem "TKBitCtl": a knob that moves goes to the parameter on that slot, and a parameter
-- that changes goes back to the knob (so a controller with lights or motors shows it). The JSFX sets its own
-- sliders for that: a script that does it would make them REAPER's "last touched" parameter each time.
--   gmem[k] value for knob k (0..7), gmem[16+k] its count; gmem[32+k] the value a controller gave it,
--   gmem[48+k] its count; gmem[64+j] how often button j (0..3) was pressed.

local r = reaper
local CTL = { on = r.GetExtState("TK Bit Devices", "controller") == "1", win = false, k = {}, mem = {}, hold = 0.5 }
local E, M, F, S, H, U, D, C, RC
local MON = 0x1000000                              -- (on the master track: the Monitoring FX)
local BTN = { "Previous page", "Next page", "Previous device", "Next device" }
for k = 1, 8 do CTL.k[k] = { val = 0 } end

CTL.DESC, CTL.FILE = "TK Bit Controller", "TK Bit Controller.jsfx"
CTL.SRC = [[
desc:TK Bit Controller
// Eight knobs for your controller, in the Monitoring FX. They follow the remote control page that is open
// in the TK Bit Devices panel. No sound goes through here. Made by the panel: changes here get lost.
options:gmem=TKBitCtl
slider1:k1=0<0,1,0.00001>Knob 1
slider2:k2=0<0,1,0.00001>Knob 2
slider3:k3=0<0,1,0.00001>Knob 3
slider4:k4=0<0,1,0.00001>Knob 4
slider5:k5=0<0,1,0.00001>Knob 5
slider6:k6=0<0,1,0.00001>Knob 6
slider7:k7=0<0,1,0.00001>Knob 7
slider8:k8=0<0,1,0.00001>Knob 8
slider9:b1=0<0,1,0.00001>Previous page
slider10:b2=0<0,1,0.00001>Next page
slider11:b3=0<0,1,0.00001>Previous device
slider12:b4=0<0,1,0.00001>Next device
in_pin:none
out_pin:none

@init
ext_noinit = 1;
own = 0; cnt = 16; was = 32;
i = 0; loop(8, own[i] = slider(i + 1); cnt[i] = gmem[16 + i]; i += 1; );

@slider
i = 0;
loop(8,
  v = slider(i + 1);
  v != own[i] ? ( own[i] = v; gmem[32 + i] = v; gmem[48 + i] += 1; );
  i += 1;
);
i = 0;
loop(4,
  v = slider(i + 9);
  v >= 0.5 && was[i] < 0.5 ? gmem[64 + i] += 1;
  was[i] = v;
  i += 1;
);

@block
m = 0; i = 0;
loop(8,
  gmem[16 + i] != cnt[i] ? (
    cnt[i] = gmem[16 + i];
    gmem[i] != own[i] ? ( own[i] = gmem[i]; slider(i + 1) = gmem[i]; m |= 1 << i; );
  );
  i += 1;
);
m ? sliderchange(m);
]]

function CTL.init(env)
  E, M, F, S, H, U, D, C, RC = env, env.M, env.F, env.S, env.H, env.U, env.D, env.C, env.RC
  env.MODS.controller = { label = "Controller", menu = "Controller", desc = CTL.DESC, file = CTL.FILE, src = CTL.SRC }
end

---------------------------------------------------------------- the JSFX in the Monitoring FX
-- its address on the master track, or nil
function CTL.fx()
  local m = r.GetMasterTrack(0)
  if CTL.idx and CTL.g and r.TrackFX_GetFXGUID(m, CTL.idx) == CTL.g then return m, CTL.idx end
  CTL.idx, CTL.g = nil, nil
  for i = 0, r.TrackFX_GetRecCount(m) - 1 do
    local ok, id = r.TrackFX_GetNamedConfigParm(m, MON + i, "fx_ident")
    if ok and id:find(CTL.FILE, 1, true) then
      CTL.idx, CTL.g = MON + i, r.TrackFX_GetFXGUID(m, MON + i)
      return m, CTL.idx
    end
  end
  return m, nil
end
-- (REAPER has no Monitoring chain yet in the first moments: tried again for a while)
function CTL.add()
  if (CTL.tries or 0) > 90 then return end
  CTL.tries = (CTL.tries or 0) + 1
  if CTL.tries == 1 and not M.install("controller") then CTL.tries = 99 end
  local m = r.GetMasterTrack(0)
  if CTL.tries < 90 then
    local i = r.TrackFX_AddByName(m, "JS:TK Theme Bit/" .. CTL.FILE, true, -1)
    if i < 0 then i = r.TrackFX_AddByName(m, "JS:" .. CTL.DESC, true, -1) end
    if i >= 0 then
      CTL.idx, CTL.g = nil, nil
      local _, one = CTL.fx()                       -- (the chain may only just have been loaded, with ours in it)
      if one and one ~= MON + i then r.TrackFX_Delete(m, MON + i) else r.TrackFX_Show(m, MON + i, 2) end
      CTL.tries, CTL.fresh = 0, true
      return
    end
  end
  if CTL.tries >= 90 then H.say("could not add " .. CTL.DESC .. " to the Monitoring FX") end
end
function CTL.set(on)
  CTL.on, CTL.tries, CTL.fresh = on, 0, true
  r.SetExtState("TK Bit Devices", "controller", on and "1" or "0", true)
end
function CTL.remove()
  CTL.set(false)
  local m, i = CTL.fx()
  if i then r.TrackFX_Delete(m, i); CTL.idx, CTL.g = nil, nil end
end

-- REAPER's learn window remembers its ticks "only when track or item is selected", "only when FX is focused"
-- and "visible". In the Monitoring FX such a knob never moves, so only soft takeover (2) stays on
function CTL.tidy(m, i)
  for p = 0, 11 do
    local key = "param." .. p .. ".learn.flags"
    local ok, v = r.TrackFX_GetNamedConfigParm(m, i, key)
    v = ok and math.floor(tonumber(v) or 0) or 0
    if v & ~2 ~= 0 then r.TrackFX_SetNamedConfigParm(m, i, key, tostring(v & 2)) end
  end
end

---------------------------------------------------------------- what the knobs follow
local function find(tr, g)                          -- a device at any depth
  if not g then return nil end
  if CTL.fi and CTL.fg == g and CTL.ft == tr and r.TrackFX_GetFXGUID(tr, CTL.fi) == g then return CTL.fi end
  local i = F.at(tr, g)
  CTL.fi, CTL.fg, CTL.ft = i, g, tr
  return i
end
local function pages(tr, i, g) return select(2, RC.entries(tr, i, g)) end
-- the devices of the track's row that have a page, in order
function CTL.devices(tr)
  local l = {}
  for i = 0, r.TrackFX_GetCount(tr) - 1 do
    local g = r.TrackFX_GetFXGUID(tr, i)
    if g and not S.hidden[g] and not S.lfo_owner[g] and #pages(tr, i, g) > 0 then l[#l + 1] = g end
  end
  return l
end
function CTL.follows(g) return CTL.on and CTL.guid == g end
-- a click in a device's remote controls pane: that one from now on
function CTL.pick(g) CTL.guid = g end
function CTL.step_dev(tr, d)
  local l = CTL.devices(tr)
  if #l == 0 then return end
  local at
  for k, g in ipairs(l) do if g == CTL.guid then at = k end end
  if not at then                                    -- (inside a container, or one without pages: from its place)
    local i, n = nil, 0
    local top = CTL.guid and (F.index(tr, CTL.guid) or select(2, F.find(tr, CTL.guid)))
    while top and top >= 0x2000000 do
      local pg = r.TrackFX_GetFXGUID(tr, top)
      top = pg and select(2, F.find(tr, pg))
    end
    for k, g in ipairs(l) do
      i = F.index(tr, g)
      if top and i and i <= top then n = k end
    end
    at = d > 0 and n or n + 1
    if n > 0 and d < 0 and F.index(tr, l[n]) == top then at = n + 1 end
  end
  at = (at - 1 + d) % #l + 1
  CTL.guid, S.guid = l[at], l[at]
end
function CTL.step_page(tr, d)
  local i = find(tr, CTL.guid)
  if not i then return end
  local pl, list = RC.entries(tr, i, CTL.guid)
  if #list == 0 then return end
  RC.go(CTL.guid, list[(RC.sel(CTL.guid, pl, list) - 1 + d) % #list + 1])
end
function CTL.press(tr, j)
  if j <= 2 then CTL.step_page(tr, j == 1 and -1 or 1) else CTL.step_dev(tr, j == 3 and -1 or 1) end
end
-- the eight targets of the page on show: { i, g, p, name }; and the device's and the page's name
function CTL.targets(tr)
  local out = {}
  local i = tr and find(tr, CTL.guid)
  if not i then return out end
  local pl, list = RC.entries(tr, i, CTL.guid)
  local e = list[RC.sel(CTL.guid, pl, list)]
  local dev = F.name(tr, i)
  if not e then return out, dev end
  if e.kind == "p" then
    for k = 1, 8 do
      local s = pl.pages[e.k].slots[k]
      local p = s and RC.resolve(tr, i, CTL.guid, s)
      if p then out[k] = { i = i, g = CTL.guid, p = p, name = s.label or s.n } end
    end
  else
    local li = F.index(tr, e.lg)
    local kind = li and F.mod_kind(tr, li)
    local lay = kind and M.PAGES[kind]
    if kind == "steps" and not F.param_index_c(tr, li, "Clock") then lay = M.STEPS_OLD end
    if kind == "lfo" then lay = F.param_index_c(tr, li, "Clock") and M.LFO_NARROW or M.LFO_OLD end
    for k, it in ipairs(lay or {}) do
      local n = it[2] or it[1] == "bip" and "Bipolar" or (it[1] == "clock" or it[1] == "clockbip") and "Clock"
      local p = n and F.param_index_c(tr, li, n)
      if p and k <= 8 then out[k] = { i = li, g = e.lg, p = p, name = it[3] or n } end
    end
  end
  return out, dev, e.name
end
-- a target's own value and setting it (a modulated one: its baseline, as the knob in the panel)
local function get(tr, t)
  local v = r.TrackFX_GetParamNormalized(tr, t.i, t.p)
  if (S.mods[t.g] or {})[t.p] then
    local mi, mp = F.mt(tr, t.i, t.p)
    return F.base_get(tr, mi, mp) or v, v, true
  end
  return v, v, false
end
local function put(tr, t, v)
  local mi, mp = F.mt(tr, t.i, t.p)
  if (S.mods[t.g] or {})[t.p] then F.base_set(tr, mi, mp, v)
  elseif mi >= 0x2000000 then F.set_norm(tr, mi, mp, v)
  else r.TrackFX_SetParamNormalized(tr, mi, mp, v) end
end

---------------------------------------------------------------- once a frame
-- the end of a controller move: the touch ends for REAPER's automation, and one undo step
local function settle(now, force)
  if not CTL.moved or not force and now - CTL.moved < 0.6 then return end
  CTL.moved = nil
  for _, K in ipairs(CTL.k) do
    local e = K.edit
    if e then
      K.edit = nil
      if r.ValidatePtr2(0, e.tr, "MediaTrack*") and r.TrackFX_GetFXGUID(e.tr, e.i) == e.g and r.TrackFX_EndParamEdit then
        r.TrackFX_EndParamEdit(e.tr, e.i, e.p)
      end
    end
  end
  r.Undo_OnStateChangeEx2(0, "Devices: controller knob", 2, -1)
end
function CTL.tick(tr)
  if not CTL.on then return end
  local now = r.time_precise()
  -- which device: the one selected last, or the one whose page was clicked; per track it is remembered
  if tr ~= CTL.tr then
    settle(now, true)
    if CTL.tr and CTL.tg then CTL.mem[CTL.tg] = CTL.guid end
    CTL.tr, CTL.tg = tr, tr and r.GetTrackGUID(tr)
    CTL.guid, CTL.seen = tr and CTL.mem[CTL.tg], S.guid
    if tr and not find(tr, CTL.guid) then CTL.guid = CTL.devices(tr)[1] end
  elseif tr and S.guid ~= CTL.seen and S.guid and F.at(tr, S.guid) then
    CTL.guid = S.guid
  end
  if tr and CTL.guid and not find(tr, CTL.guid) then CTL.guid = CTL.devices(tr)[1] end
  local m, idx = CTL.fx()
  if not idx then CTL.add(); return end
  if now - (CTL.tidy_t or -9) > 1 then CTL.tidy_t = now; CTL.tidy(m, idx) end
  r.gmem_attach("TKBitCtl")
  local first = CTL.fresh or CTL.cnt == nil
  if first then
    CTL.cnt, CTL.btn, CTL.fresh = {}, {}, false
    for k = 1, 8 do CTL.cnt[k] = r.gmem_read(47 + k); CTL.k[k].key = nil end
    for j = 1, 4 do CTL.btn[j] = r.gmem_read(63 + j) end
  end
  for j = 1, 4 do
    local n = r.gmem_read(63 + j)
    if n ~= CTL.btn[j] then
      CTL.btn[j], CTL.k[j].press = n, now
      if tr and not S.learn then settle(now, true); CTL.press(tr, j) end
    end
  end
  local tg, dev, page = CTL.targets(tr)
  CTL.tg_now, CTL.dev, CTL.page = tg, dev, page
  for k = 1, 8 do
    local K, t = CTL.k[k], tg[k]
    local key = t and t.g .. ":" .. t.p or "-"
    local n, push = r.gmem_read(47 + k), nil
    local hit = n ~= CTL.cnt[k]
    CTL.cnt[k] = n
    if hit then K.val, K.heard = r.gmem_read(31 + k), now end
    if key ~= K.key then                            -- another page: the knob takes over its value
      K.key, K.at = key, nil
      push = t and H.clamp(get(tr, t), 0, 1) or 0
      K.last = push
    elseif t then
      if hit and not S.learn then
        put(tr, t, K.val)
        K.at, K.last, K.edit, CTL.moved = now, H.clamp(get(tr, t), 0, 1), { tr = tr, i = t.i, g = t.g, p = t.p }, now
      else
        local v = H.clamp(get(tr, t), 0, 1)
        -- (just turned: what the plug-in makes of it, a step or a rounded value, does not turn the knob back)
        if K.at and now - K.at < CTL.hold then K.last = v
        elseif math.abs(v - (K.last or -1)) > 0.00002 then push, K.last = v, v end
      end
    end
    if push and (first or math.abs(push - K.val) > 0.000005) then
      K.val = push
      r.gmem_write(k - 1, push)
      r.gmem_write(15 + k, r.gmem_read(15 + k) + 1)
    end
  end
  r.gmem_attach("TKBitSpec")                        -- (the panel's own, for its meters and devices)
  S.gmem = true
  settle(now)
end

---------------------------------------------------------------- the window ("..." menu > Controller knobs)
-- what a parameter of the JSFX has learned, as text
local function learned(m, i, p)
  local function cp(n)
    local ok, v = r.TrackFX_GetNamedConfigParm(m, i, "param." .. p .. ".learn." .. n)
    return ok and v or ""
  end
  local osc = cp("osc")
  if osc ~= "" then return osc end
  local a, b = math.floor(tonumber(cp("midi1")) or 0), math.floor(tonumber(cp("midi2")) or 0)
  if a == 0 then return nil end
  local st, ch = a & 0xF0, (a & 15) + 1
  return (st == 0xB0 and "CC " .. b or st == 0x90 and "Note " .. b or st == 0xE0 and "Pitch" or "MIDI") .. (ch > 1 and " ch " .. ch or "")
end
local function learn_key(ctx, m, i, p, w, what)
  local l = i and learned(m, i, p)
  if U.key("cl" .. p, l and H.fit(l, w - 6) or "Learn", false, w, 18, (l and "Learned: " .. l .. "\nClick: change or remove it" or "Click, then " .. what
    .. " on your controller") .. "\n(REAPER's own learn window, MIDI or OSC)") and i then
    r.defer(function()                             -- (its window holds this script: never while the panel is drawn)
      if not r.ValidatePtr2(0, m, "MediaTrack*") or r.TrackFX_GetFXGUID(m, i) ~= CTL.g then return end
      r.TrackFX_SetParamNormalized(m, i, p, r.TrackFX_GetParamNormalized(m, i, p))    -- (now it is the last touched one)
      r.Main_OnCommand(41144, 0)
    end)
  end
end
function CTL.window()
  if not CTL.win then return end
  local ctx = E.ctx()
  r.ImGui_SetNextWindowSize(ctx, 452, 408, r.ImGui_Cond_FirstUseEver())
  U.win_push(0x1E1E1EFF)
  local vis, open = r.ImGui_Begin(ctx, "TK Bit - Controller knobs###tkbitctl", true,
    r.ImGui_WindowFlags_NoCollapse() | (r.ImGui_WindowFlags_NoDocking and r.ImGui_WindowFlags_NoDocking() or 0))
  U.win_pop()
  if vis then
    local tr = CTL.tr
    local m, i = CTL.fx()
    local function para(s, col)
      r.ImGui_PushTextWrapPos(ctx, 0)
      U.text_col(col or C.dim, s)
      r.ImGui_PopTextWrapPos(ctx)
    end
    r.ImGui_Dummy(ctx, 1, 2)
    if U.key("ctlon", CTL.on and "Controller knobs: on" or "Controller knobs: off", CTL.on, 160, 22,
      "Eight knobs for your controller that follow the remote control page you work on") then CTL.set(not CTL.on) end
    if i then
      r.ImGui_SameLine(ctx, 0, 6)
      if U.key("ctlrem", "Remove the plug-in", false, 120, 22, "Off, and TK Bit Controller out of the Monitoring FX.\nWhat your controller learned goes with it") then
        H.later(CTL.remove)
      end
    end
    r.ImGui_Dummy(ctx, 1, 4)
    if not CTL.on then
      para("Your controller's knobs on the remote control page you work on: select another device or page and they "
        .. "go along. Set up once, for every project.")
      r.ImGui_Dummy(ctx, 1, 4)
      para("On puts a small plug-in without sound, TK Bit Controller, in REAPER's Monitoring FX. MIDI learn, OSC and "
        .. "ReaLearn all reach its knobs.")
    else
      local dl = r.ImGui_GetWindowDrawList(ctx)
      local tg, now = CTL.tg_now or {}, r.time_precise()
      para(CTL.page and (CTL.dev .. "  -  " .. CTL.page) or CTL.dev and (CTL.dev .. "  -  no remote control page yet: open its Remote controls and make one")
        or "No device with a remote control page on this track", CTL.page and C.text or C.accent)
      r.ImGui_Dummy(ctx, 1, 4)
      local x0, y0 = r.ImGui_GetCursorScreenPos(ctx)
      local cw, ch = 106, 84
      for k = 1, 8 do
        local x, y = x0 + ((k - 1) % 4) * (cw + 4), y0 + ((k - 1) // 4) * (ch + 4)
        local t = tg[k]
        if t and (not tr or not r.ValidatePtr2(0, tr, "MediaTrack*") or r.TrackFX_GetFXGUID(tr, t.i) ~= t.g) then t = nil end
        r.ImGui_DrawList_AddRectFilled(dl, x, y, x + cw, y + ch, C.headbox, 3)
        r.ImGui_DrawList_AddText(dl, x + 5, y + 3, C.dim, tostring(k))
        if now - (CTL.k[k].heard or -9) < 0.4 then r.ImGui_DrawList_AddRect(dl, x, y, x + cw, y + ch, C.accent, 3, 0, 1.5) end
        local name = t and t.name or "-"
        if t then
          local base, cur, modded = get(tr, t)
          U.knob(dl, x + cw / 2, y + 22, 13, base, cur, modded, now - (CTL.k[k].heard or -9) < 0.4)
        else
          r.ImGui_DrawList_AddCircle(dl, x + cw / 2, y + 22, 13, C.dim, 24, 1)
        end
        local s = H.fit(name, cw - 8)
        r.ImGui_DrawList_AddText(dl, x + (cw - r.ImGui_CalcTextSize(ctx, s)) / 2, y + 43, t and C.label or C.dim, s)
        r.ImGui_SetCursorScreenPos(ctx, x + 8, y + 61)
        learn_key(ctx, m, i, k - 1, cw - 16, "turn a knob")
      end
      y0 = y0 + 2 * (ch + 4) + 2
      for j = 1, 4 do
        local x = x0 + (j - 1) * (cw + 4)
        r.ImGui_SetCursorScreenPos(ctx, x, y0)
        if U.key("cb" .. j, BTN[j], false, cw, 20, "Click: now. Learn: with a button of your controller") and tr then
          H.later(function() if CTL.tr == tr and r.ValidatePtr2(0, tr, "MediaTrack*") then CTL.press(tr, j) end end)
        end
        if now - (CTL.k[j].press or -9) < 0.4 then r.ImGui_DrawList_AddRect(dl, x, y0, x + cw, y0 + 20, C.accent, 3, 0, 1.5) end
        r.ImGui_SetCursorScreenPos(ctx, x + 8, y0 + 23)
        learn_key(ctx, m, i, 7 + j, cw - 16, "press a button")
      end
      r.ImGui_SetCursorScreenPos(ctx, x0, y0 + 48)
      para("With ReaLearn: touch a knob of TK Bit Controller in the Monitoring FX and learn it as the target. "
        .. "Knobs without an end stop fit best; for others, ReaLearn's or REAPER's soft takeover avoids jumps.")
      r.ImGui_Dummy(ctx, 1, 2)
      para("A knob lights up when your controller reaches it. The knobs work while the Devices panel is open.")
    end
    r.ImGui_End(ctx)
  end
  if not open then CTL.win = false end
end

return CTL
