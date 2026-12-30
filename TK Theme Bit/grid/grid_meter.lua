-- TK Grid: how loud it is (the meter in Out), and typing a value for a knob.
return function(Gen, K, ImGui)
local r = reaper
local M = { L = 0, R = 0, top = 0, at = 0, over = false }

-- the meter: from -48 to +6 dB, the plug-in's highest since the last look
local LOW, HIGH = -48, 6
local function db(v) return v > 1e-6 and 20 * math.log(v, 10) or -120 end
local function place(v) return math.max(0, math.min(1, (db(v) - LOW) / (HIGH - LOW))) end
function M.clear() M.L, M.R, M.top, M.over = 0, 0, 0, false end
-- once a frame; key: which plug-in it is about
function M.read(key)
  local now = r.time_precise() local dt = math.min(.2, now - (M.t or now)) M.t = now
  local a, b = r.gmem_read(60), r.gmem_read(61) r.gmem_write(60, 0) r.gmem_write(61, 0)
  if key ~= M.key then M.key = key M.clear() return end
  local fall = 10 ^ (-26 * dt / 20) M.L, M.R = math.max(a, M.L * fall), math.max(b, M.R * fall)
  local v = math.max(a, b) if v >= M.top or now - M.at > 2 then M.top, M.at = v, now end if v > 1 then M.over = true end
end
function M.draw(dl, X, Y, z, x, y, w, lit)
  local t = M.over and "too loud" or M.top > 10 ^ (-60 / 20) and ("%.1f"):format(db(M.top)) or "- -"
  local size = 11 local c = M.over and 0xFF5A4AFF or lit and K.TXT or K.DIM
  K.text(dl, X(x + w - 9) - K.width(M.ctx, t, size * z), Y(y + 4), c, t, size * z)
  local x0, x1 = x + 9, x + w - 9
  for i, v in ipairs { M.L, M.R } do local y0 = y + 23 + (i - 1) * 8
    ImGui.DrawList_AddRectFilled(dl, X(x0), Y(y0), X(x1), Y(y0 + 6), K.WELL, 1.5 * z)
    local at, from = place(v), 0 for _, q in ipairs { { -9, 0x2FBF71FF }, { 0, 0xE8C547FF }, { HIGH, 0xFF5A4AFF } } do local to = (q[1] - LOW) / (HIGH - LOW)
      if at > from then ImGui.DrawList_AddRectFilled(dl, X(x0 + from * (x1 - x0)), Y(y0 + 1), X(x0 + math.min(at, to) * (x1 - x0)), Y(y0 + 5), q[2]) end from = to end end
  local zero = X(x0 + -LOW / (HIGH - LOW) * (x1 - x0)) ImGui.DrawList_AddLine(dl, zero, Y(y + 22), zero, Y(y + 38), 0xFFFFFF50, 1)
end

-- what was typed as a value of this knob: 440, 1.2k, 0,5, 2 s at a knob in ms, 40 % at one from 0 to 1. nil: not a number
function M.value(k, s)
  s = s:lower():gsub(",", "."):gsub("%s+", "") if s:match("^%-inf") then return k[4] end
  local n, unit = s:match("^([+-]?%d+%.?%d*)(.*)$") if not n then n, unit = s:match("^([+-]?%.%d+)(.*)$") end
  if not n or not unit:match("^%a*%%?$") then return end local v = tonumber(n)
  if unit:sub(1, 1) == "k" then v = v * 1000 elseif unit == "s" and k[2]:find("(ms)", 1, true) then v = v * 1000 elseif unit == "ms" and k[2]:find("(s)", 1, true) then v = v / 1000
  elseif unit == "%" and not k[2]:find("%", 1, true) and k[5] <= 1 then v = v / 100 end
  if k[6] >= 1 then v = math.floor(v / k[6] + .5) * k[6] end
  return math.max(k[4], math.min(k[5], v))
end
-- a small field at the knob. put(v): sets it
function M.open(name, k, v, x, y, put) M.edit = { name = name, k = k, was = ("%.5g"):format(v), x = x, y = y, put = put, new = true } M.edit.s = M.edit.was end
local function done(e) M.edit = nil if e.s ~= e.was then local v = M.value(e.k, e.s) if v then e.put(v) end end end
function M.typing(ctx)
  local e = M.edit if not e then return end
  if e.new then ImGui.OpenPopup(ctx, "##value") ImGui.SetNextWindowPos(ctx, e.x, e.y, ImGui.Cond_Appearing, .5, 0) end
  ImGui.PushStyleVar(ctx, ImGui.StyleVar_WindowPadding, 8, 7) ImGui.PushStyleColor(ctx, ImGui.Col_PopupBg, 0x1C1C1CFF) ImGui.PushStyleColor(ctx, ImGui.Col_FrameBg, 0x2E2E2EFF)
  if ImGui.BeginPopup(ctx, "##value") then
    local unit = e.k[2]:match("%((.-)%)") or "" ImGui.TextDisabled(ctx, e.name)
    ImGui.SetNextItemWidth(ctx, 84) if e.new then ImGui.SetKeyboardFocusHere(ctx) end
    local _, s = ImGui.InputText(ctx, "##v", e.s, ImGui.InputTextFlags_AutoSelectAll) e.s = s
    local enter = ImGui.IsItemDeactivated(ctx) and (ImGui.IsKeyDown(ctx, ImGui.Key_Enter) or ImGui.IsKeyDown(ctx, ImGui.Key_KeypadEnter))
    if unit ~= "" then ImGui.SameLine(ctx, 0, 6) ImGui.TextDisabled(ctx, unit) end
    local ok = M.value(e.k, s) if ok then ImGui.TextDisabled(ctx, ("%.5g to %.5g"):format(e.k[4], e.k[5])) else ImGui.TextColored(ctx, 0xFF7A6AFF, "Not a number") end
    if ImGui.IsKeyPressed(ctx, ImGui.Key_Escape, false) then M.edit = nil ImGui.CloseCurrentPopup(ctx) elseif enter and ok then done(e) ImGui.CloseCurrentPopup(ctx) elseif enter then e.new = true end
    if M.edit and not enter then e.new = false end
    ImGui.EndPopup(ctx)
  elseif not e.new then done(e) end -- (a click beside it: what was typed counts)
  ImGui.PopStyleColor(ctx, 2) ImGui.PopStyleVar(ctx)
end
return M
end
