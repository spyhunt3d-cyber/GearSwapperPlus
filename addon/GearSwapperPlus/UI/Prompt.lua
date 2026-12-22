-- UI/Prompt.lua: the floating Ask First button. When a rule with "Ask First"
-- applies, a row shows what it would change (tracking, items) with Swap and
-- Skip. Nothing changes until you click. Movable (drag) and resizable (corner
-- grip, right-click resets); spot and size saved in GearSwapperPlusDB.ui.prompt.
local _, IS = ...
IS = IS or {}

local P = {}
IS.Prompt = P

local FONT = STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF"
local ROW_W, ROW_H, GAP, MAX_ROWS, MAX_ICONS = 440, 52, 6, 4, 4
local SCALE_MIN, SCALE_MAX = 0.6, 1.8

local C = {
  bg    = { 0.06, 0.07, 0.09, 0.96 },
  edge  = { 0.31, 0.76, 0.97, 1 },
  line  = { 0.18, 0.21, 0.25, 1 },
  btn   = { 0.09, 0.19, 0.25, 1 },
  btnHi = { 0.14, 0.27, 0.35, 1 },
  wait  = { 0.16, 0.14, 0.06, 1 },
  skip  = { 0.10, 0.11, 0.14, 1 },
  muted = { 0.60, 0.62, 0.65, 1 },
  gold  = { 1.00, 0.82, 0.20, 1 },
  white = { 1, 1, 1, 1 },
}

local function setColor(t, c)
  if t.SetColorTexture then t:SetColorTexture(c[1], c[2], c[3], c[4] or 1)
  else t:SetTexture(c[1], c[2], c[3], c[4] or 1) end
end

local function fill(f, c)
  local t = f:CreateTexture(nil, "BACKGROUND")
  t:SetAllPoints()
  setColor(t, c)
  return t
end

local function border(f, c)
  local edges = {}
  for _, e in ipairs({ { "TOPLEFT", "TOPRIGHT", nil, 1 }, { "BOTTOMLEFT", "BOTTOMRIGHT", nil, 1 },
                       { "TOPLEFT", "BOTTOMLEFT", 1, nil }, { "TOPRIGHT", "BOTTOMRIGHT", 1, nil } }) do
    local t = f:CreateTexture(nil, "BORDER")
    setColor(t, c)
    t:SetPoint(e[1])
    t:SetPoint(e[2])
    if e[3] then t:SetWidth(e[3]) end
    if e[4] then t:SetHeight(e[4]) end
    edges[#edges + 1] = t
  end
  return edges
end

local function recolor(edges, c) for _, t in ipairs(edges) do setColor(t, c) end end

local function text(parent, size, c)
  local fs = parent:CreateFontString(nil, "OVERLAY")
  fs:SetFont(FONT, size, "")
  fs:SetTextColor(c[1], c[2], c[3], c[4] or 1)
  fs:SetJustifyH("LEFT")
  if fs.SetWordWrap then fs:SetWordWrap(false) end
  return fs
end

local function opts()
  IS.db.ui = IS.db.ui or {}
  IS.db.ui.prompt = IS.db.ui.prompt or {}
  return IS.db.ui.prompt
end

local function save(f)
  local o = opts()
  local left, top = tonumber(f:GetLeft()), tonumber(f:GetTop())
  if left and top then o.left, o.top = left, top end
  o.scale = tonumber(f:GetScale()) or 1
end

local function place(f)
  local o = opts()
  f:SetScale(o.scale or 1)
  f:ClearAllPoints()
  if o.left and o.top then
    f:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", o.left, o.top)
  else
    f:SetPoint("BOTTOM", UIParent, "BOTTOM", 0, 190)
  end
end

local function startMove(self)
  local f = P.frame
  if f then f:StartMoving() end
end
local function stopMove(self)
  local f = P.frame
  if f then f:StopMovingOrSizing() save(f) end
end

-- corner grip: drag to scale, right-click for normal size
local function grip(f)
  local g = CreateFrame("Button", nil, f)
  g:SetSize(14, 14)
  g:SetPoint("BOTTOMRIGHT", -1, 1)
  g:SetFrameLevel((tonumber(f:GetFrameLevel()) or 1) + 10)
  g.dots = {}
  for _, d in ipairs({ { 10, 3 }, { 6, 7 }, { 10, 7 }, { 2, 11 }, { 6, 11 }, { 10, 11 } }) do
    local t = g:CreateTexture(nil, "OVERLAY")
    t:SetSize(2, 2)
    t:SetPoint("TOPLEFT", d[1], -d[2])
    setColor(t, C.edge)
    g.dots[#g.dots + 1] = t
  end
  g:RegisterForClicks("LeftButtonUp", "RightButtonUp")
  g:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_TOPLEFT")
    GameTooltip:AddLine("Resize")
    GameTooltip:AddLine("Drag to make the button bigger or smaller.", 1, 1, 1)
    GameTooltip:AddLine("Right-Click: Normal Size", 0.6, 0.62, 0.66)
    GameTooltip:Show()
  end)
  g:SetScript("OnLeave", function() GameTooltip:Hide() end)
  g:SetScript("OnMouseDown", function(self, btn)
    if btn ~= "LeftButton" or not GetCursorPosition then return end
    local s, left, top = tonumber(f:GetScale()) or 1, tonumber(f:GetLeft()), tonumber(f:GetTop())
    if not (left and top) then return end
    local pe = (tonumber(f:GetEffectiveScale()) or s) / s
    local cx = GetCursorPosition() / pe
    self.drag = { s = s, left = left * s, top = top * s, dist = math.max(cx - left * s, 40), pe = pe }
    self:SetScript("OnUpdate", function()
      local d = self.drag
      if not d then return end
      local ns = d.s * (GetCursorPosition() / d.pe - d.left) / d.dist
      ns = math.max(SCALE_MIN, math.min(SCALE_MAX, ns))
      f:SetScale(ns)
      f:ClearAllPoints()
      f:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", d.left / ns, d.top / ns)
    end)
  end)
  g:SetScript("OnMouseUp", function(self, btn)
    self:SetScript("OnUpdate", nil)
    self.drag = nil
    if btn == "RightButton" then
      local s, left, top = tonumber(f:GetScale()) or 1, tonumber(f:GetLeft()), tonumber(f:GetTop())
      f:SetScale(1)
      if left and top then
        f:ClearAllPoints()
        f:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", left * s, top * s)
      end
    end
    save(f)
  end)
  return g
end

local function smallButton(parent, w, h, label, base, onClick)
  local b = CreateFrame("Button", nil, parent)
  b:SetSize(w, h)
  b.base = base
  b.bg = fill(b, base)
  b.edges = border(b, C.edge)
  b.text = text(b, 13, C.white)
  b.text:SetPoint("CENTER")
  b.text:SetJustifyH("CENTER")
  b.text:SetText(label)
  b:SetScript("OnEnter", function(self) setColor(self.bg, C.btnHi) end)
  b:SetScript("OnLeave", function(self) setColor(self.bg, self.base) end)
  b:SetScript("OnClick", onClick)
  b:RegisterForDrag("LeftButton")
  return b
end

local function buildRow(f, i)
  local r = CreateFrame("Frame", nil, f)
  r:SetSize(ROW_W, ROW_H)
  r:SetPoint("TOPLEFT", 0, -(i - 1) * (ROW_H + GAP))
  r:EnableMouse(true)
  r:RegisterForDrag("LeftButton")
  r:SetScript("OnDragStart", startMove)
  r:SetScript("OnDragStop", stopMove)
  fill(r, C.bg)
  border(r, C.edge)

  r.icon = r:CreateTexture(nil, "ARTWORK")
  r.icon:SetSize(36, 36)
  r.icon:SetPoint("LEFT", 8, 0)
  r.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)

  r.skip = smallButton(r, 28, 36, "x", C.skip, function(self) IS.Engine.skip(self:GetParent().id) end)
  r.skip:SetPoint("RIGHT", -8, 0)
  recolor(r.skip.edges, C.line)
  r.skip:SetScript("OnEnter", function(self)
    setColor(self.bg, C.btnHi)
    GameTooltip:SetOwner(self, "ANCHOR_TOP")
    GameTooltip:AddLine("Skip")
    GameTooltip:AddLine("Leave things as they are until this rule stops and starts again.", 1, 1, 1, true)
    GameTooltip:Show()
  end)
  r.skip:SetScript("OnLeave", function(self) setColor(self.bg, self.base) GameTooltip:Hide() end)
  r.skip:SetScript("OnDragStart", startMove)
  r.skip:SetScript("OnDragStop", stopMove)

  r.swap = smallButton(r, 96, 36, "Swap", C.btn, function(self) IS.Engine.approve(self:GetParent().id) end)
  r.swap:SetPoint("RIGHT", r.skip, "LEFT", -6, 0)
  r.swap:SetScript("OnDragStart", startMove)
  r.swap:SetScript("OnDragStop", stopMove)

  r.items = {}
  for k = 1, MAX_ICONS do
    local b = CreateFrame("Button", nil, r)
    b:SetSize(26, 26)
    b:SetPoint("RIGHT", r.swap, "LEFT", -6 - (MAX_ICONS - k) * 28, 0)
    b.tex = b:CreateTexture(nil, "ARTWORK")
    b.tex:SetAllPoints()
    b.tex:SetTexCoord(0.07, 0.93, 0.07, 0.93)
    b:SetScript("OnEnter", function(self)
      if not self.link then return end
      GameTooltip:SetOwner(self, "ANCHOR_TOP")
      if self.link:find("|H") then GameTooltip:SetHyperlink(self.link:match("|H(.-)|h") or self.link)
      else GameTooltip:AddLine(self.link) end
      GameTooltip:Show()
    end)
    b:SetScript("OnLeave", function() GameTooltip:Hide() end)
    b:RegisterForDrag("LeftButton")
    b:SetScript("OnDragStart", startMove)
    b:SetScript("OnDragStop", stopMove)
    r.items[k] = b
  end

  r.why = text(r, 11, C.muted)
  r.why:SetPoint("TOPLEFT", r.icon, "TOPRIGHT", 10, -2)
  r.what = text(r, 14, C.white)
  r.what:SetPoint("BOTTOMLEFT", r.icon, "BOTTOMRIGHT", 10, 2)
  return r
end

local function build()
  local f = CreateFrame("Frame", "GearSwapperPlusPrompt", UIParent)
  f:SetSize(ROW_W, ROW_H)
  f:SetFrameStrata("MEDIUM")
  f:SetMovable(true)
  f:SetClampedToScreen(true)
  f.rows = {}
  for i = 1, MAX_ROWS do f.rows[i] = buildRow(f, i) end
  f.grip = grip(f)
  place(f)
  f:Hide()
  return f
end

-- "Track Undead + 2 items", "3 items", "Thrash Blade"
function P.whatText(a)
  local parts = {}
  if a.tracking then parts[#parts + 1] = IS.Tracking.name(a.tracking) end
  local n = #a.items
  if n == 1 then
    parts[#parts + 1] = "|cffffd133" .. IS.Items.name(a.items[1].item) .. "|r"
  elseif n > 1 then
    parts[#parts + 1] = "|cffffd133" .. n .. " items|r"
  end
  return table.concat(parts, " |cff9a9ea6+|r ")
end

function P.whyText(rule)
  local c = rule.conditions and rule.conditions[1]
  local why = c and IS.Conditions.describe(c) or nil
  return rule.name .. (why and ("  ·  " .. why) or "")
end

function P.refresh()
  local list = {}
  if IS.char and not IS.char.paused then
    for _, a in pairs(IS.Engine.asking or {}) do
      if a.tracking or #a.items > 0 then list[#list + 1] = a end
    end
  end
  table.sort(list, function(x, y)
    return (tonumber(x.rule.id) or 0) < (tonumber(y.rule.id) or 0)
  end)
  if #list == 0 then
    if P.frame then P.frame:Hide() end
    return
  end
  local f = P.frame or build()
  P.frame = f
  local combat = (InCombatLockdown and InCombatLockdown()) and true or false
  local shown = math.min(#list, MAX_ROWS)
  for i, r in ipairs(f.rows) do
    local a = list[i]
    if a and i <= MAX_ROWS then
      r.id = a.rule.id
      r.icon:SetTexture(IS.Rules.iconOf(a.rule) or (a.tracking and IS.Tracking.icon(a.tracking)) or "Interface\\Icons\\INV_Misc_Gear_01")
      r.why:SetText(P.whyText(a.rule))
      r.what:SetText(P.whatText(a))
      local k = 0
      for _, b in ipairs(r.items) do b:Hide() b.link = nil end
      if a.tracking then
        k = k + 1
        local b = r.items[k]
        b.tex:SetTexture(IS.Tracking.icon(a.tracking))
        b.link = IS.Tracking.name(a.tracking)
        b:Show()
      end
      for _, it in ipairs(a.items) do
        if k >= MAX_ICONS then break end
        k = k + 1
        local b = r.items[k]
        b.tex:SetTexture(IS.Items.icon(it.item.link or it.item.id) or "Interface\\PaperDoll\\UI-Backpack-EmptySlot")
        b.link = it.item.link or IS.Items.name(it.item)
        b:Show()
      end
      -- keep the text clear of the icons
      local textW = ROW_W - 8 - 36 - 10 - 6 - k * 28 - 96 - 6 - 28 - 8 - 6
      r.why:SetWidth(textW)
      r.what:SetWidth(textW)
      local wait = combat and a.armor
      r.swap.text:SetText(wait and "After Combat" or "Swap")
      r.swap.base = wait and C.wait or C.btn
      setColor(r.swap.bg, r.swap.base)
      recolor(r.swap.edges, wait and C.gold or C.edge)
      r.swap.text:SetTextColor(wait and 1 or 1, wait and 0.91 or 1, wait and 0.65 or 1)
      r:Show()
    else
      r:Hide()
    end
  end
  f:SetHeight(shown * ROW_H + (shown - 1) * GAP)
  f.grip:ClearAllPoints()
  f.grip:SetPoint("BOTTOMRIGHT", f.rows[shown], "BOTTOMRIGHT", -1, 1)
  f:Show()
end

IS:On("STATE", function() P.refresh() end)

local ev = CreateFrame("Frame")
ev:RegisterEvent("PLAYER_REGEN_DISABLED")
ev:RegisterEvent("PLAYER_REGEN_ENABLED")
ev:SetScript("OnEvent", function() if IS.char then P.refresh() end end)
