-- UI/Trinkets.lua: on-screen trinket buttons. Alt-Click a trinket slot (on the
-- character sheet or in the GearSwapper+ window) to show or hide its button.
--   Left-click or its key: use the trinket. Hover: a flyout with the trinkets in
--   your bags, click one to wear it. Drag: move. Right-click: options.
--
-- The buttons are secure (the game only lets those use items in combat), so
-- showing, moving, resizing and key changes only happen out of combat. The
-- flyout isn't secure and works any time; in combat its picks wait.
local _, IS = ...
IS = IS or {}

local B = {}
IS.TrinketUI = B

local T, I, S, E = IS.Trinkets, IS.Items, IS.Slots, IS.Engine

local FONT = STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF"
local EMPTY = "Interface\\PaperDoll\\UI-Backpack-EmptySlot"
local SIZE, CELL, GAP, PER_COL = 40, 34, 3, 6
local SIZES = { { "Small", 0.8 }, { "Normal", 1 }, { "Large", 1.3 }, { "Extra Large", 1.6 } }
local SIDES = { { "auto", "Automatic" }, { "left", "Left" }, { "right", "Right" }, { "up", "Above" }, { "down", "Below" } }

local C = {
  bg     = { 0.06, 0.07, 0.09, 0.96 },
  line   = { 0.22, 0.24, 0.29, 1 },
  accent = { 0.31, 0.76, 0.97, 1 },
  gold   = { 1.00, 0.82, 0.20, 1 },
  glow   = { 1.00, 0.90, 0.35, 1 },
  muted  = { 0.58, 0.60, 0.65, 1 },
  white  = { 1, 1, 1, 1 },
}

B.buttons = {}

local function setColor(t, c)
  if t.SetColorTexture then t:SetColorTexture(c[1], c[2], c[3], c[4] or 1)
  else t:SetTexture(c[1], c[2], c[3], c[4] or 1) end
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
  fs:SetFont(FONT, size, "OUTLINE")
  fs:SetTextColor(c[1], c[2], c[3], c[4] or 1)
  return fs
end

-- out of combat only; says so otherwise
local function allowed()
  if InCombatLockdown and InCombatLockdown() then
    IS:Print("the game doesn't allow that in combat. Try again afterwards.")
    return false
  end
  return true
end

-- Icon, border, cooldown sweep and time: shared by the buttons and the flyout.
local function dress(b)
  local bg = b:CreateTexture(nil, "BACKGROUND")
  bg:SetAllPoints()
  setColor(bg, C.bg)
  b.edges = border(b, C.line)
  b.icon = b:CreateTexture(nil, "ARTWORK")
  b.icon:SetPoint("TOPLEFT", 1, -1)
  b.icon:SetPoint("BOTTOMRIGHT", -1, 1)
  b.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
  b.cd = CreateFrame("Cooldown", nil, b, "CooldownFrameTemplate")
  b.cd:ClearAllPoints()
  b.cd:SetPoint("TOPLEFT", 1, -1)
  b.cd:SetPoint("BOTTOMRIGHT", -1, 1)
  if b.cd.SetDrawEdge then b.cd:SetDrawEdge(false) end
  if b.cd.SetHideCountdownNumbers then b.cd:SetHideCountdownNumbers(true) end
  b.cd.noCooldownCount = true      -- we write the time ourselves
  b.cd:EnableMouse(false)
  -- text sits above the sweep
  b.over = CreateFrame("Frame", nil, b)
  b.over:SetAllPoints()
  b.over:SetFrameLevel((tonumber(b.cd:GetFrameLevel()) or 1) + 2)
  b.over:EnableMouse(false)
  b.time = text(b.over, 14, C.white)
  b.time:SetPoint("CENTER", 0, 0)
end

-- shared with the weapon button
B.kit = { C = C, setColor = setColor, border = border, recolor = recolor, text = text, allowed = allowed, dress = dress }

local function showCooldown(b, start, dur)
  local left = math.max(0, start + dur - ((GetTime and GetTime()) or 0))
  if left <= 0 then start, dur = 0, 0 end
  if b.cdStart ~= start or b.cdDur ~= dur then
    b.cdStart, b.cdDur = start, dur
    b.cd:SetCooldown(start, dur)
  end
  b.time:SetText(T.timeText(left))
end

----------------------------------------------------------------------
-- Position and size (kept in screen units, so resizing doesn't move them)
----------------------------------------------------------------------
local function place(b)
  local o = T.opts()
  local p = o[b.inv]
  b:SetScale(o.scale)
  b:ClearAllPoints()
  if p.x and p.y then
    b:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", p.x / o.scale, p.y / o.scale)
  else
    b:SetPoint("CENTER", UIParent, "CENTER", (b.inv == 13 and -1 or 1) * (SIZE / 2 + 3), -120 / o.scale)
  end
end

local function savePlace(b)
  local s, left, top = tonumber(b:GetScale()) or 1, tonumber(b:GetLeft()), tonumber(b:GetTop())
  if left and top then
    local p = T.opts()[b.inv]
    p.x, p.y = left * s, top * s
  end
end

local function stopMove(b)
  if not b.moving then return end
  b.moving = nil
  b:StopMovingOrSizing()
  savePlace(b)
end

----------------------------------------------------------------------
-- Flyout
----------------------------------------------------------------------
local fly

local function flyTooltip(c)
  GameTooltip:SetOwner(fly, "ANCHOR_NONE")
  -- on the far side of the flyout, clear of the buttons
  if fly.side == "left" then GameTooltip:SetPoint("BOTTOMRIGHT", fly, "BOTTOMLEFT", -6, 0)
  else GameTooltip:SetPoint("BOTTOMLEFT", fly, "BOTTOMRIGHT", 6, 0) end
  GameTooltip:SetHyperlink(c.entry.link)
  local q = T.queued[fly.inv]
  GameTooltip:AddLine(" ")
  if q and I.sameRef(q, c.entry) then
    GameTooltip:AddLine("Waiting to go on. Click to cancel.", 1, 0.82, 0.2)
  elseif E.inCombat() then
    GameTooltip:AddLine("Click: Wear it when combat ends.", 1, 0.82, 0.2)
  else
    GameTooltip:AddLine("Click: Wear it as " .. S.name(fly.inv) .. ".", 0.6, 0.62, 0.66)
  end
  GameTooltip:Show()
end

local function cell(i)
  local c = fly.cells[i]
  if c then return c end
  c = CreateFrame("Button", nil, fly)
  c:SetSize(CELL, CELL)
  dress(c)
  c:RegisterForClicks("LeftButtonUp")
  c:SetScript("OnClick", function(self)
    local inv = fly.inv
    local r = T.pick(inv, I.ref(self.entry.link))
    if r == "worn" then fly:Hide() GameTooltip:Hide() else flyTooltip(self) end
    B.refresh()
  end)
  c:SetScript("OnEnter", function(self) self.over_ = true recolor(self.edges, C.accent) flyTooltip(self) end)
  c:SetScript("OnLeave", function(self) self.over_ = nil B.drawFlyout() GameTooltip:Hide() end)
  fly.cells[i] = c
  return c
end

local function buildFlyout()
  local f = CreateFrame("Frame", "GearSwapperPlusTrinketFlyout", UIParent)
  f:SetFrameStrata("HIGH")
  f:SetClampedToScreen(true)
  f:EnableMouse(true)
  local bg = f:CreateTexture(nil, "BACKGROUND")
  bg:SetAllPoints()
  setColor(bg, C.bg)
  border(f, C.line)
  f.cells = {}
  f.none = text(f, 11, C.muted)
  f.none:SetPoint("CENTER")
  f.none:SetText("No other trinkets")
  f:Hide()
  return f
end

-- Cooldowns and borders of the open flyout.
function B.drawFlyout()
  if not (fly and fly.inv and fly:IsShown()) then return end
  local q = T.queued[fly.inv]
  for i = 1, fly.count or 0 do
    local c = fly.cells[i]
    showCooldown(c, T.bagCooldown(c.entry))
    if not c.over_ then
      recolor(c.edges, q and I.sameRef(q, c.entry) and C.gold or C.line)
    end
  end
end

-- Which side of a button its flyout opens on. Automatic: above or below, away
-- from the nearer screen edge, or beside it if the other button is in the way.
function B.sideOf(b)
  local want = T.opts().side
  if want and want ~= "auto" then return want end
  local x, y = b:GetCenter()
  x, y = tonumber(x), tonumber(y)
  local s = tonumber(b:GetScale()) or 1
  local w, h = tonumber((UIParent:GetWidth())), tonumber((UIParent:GetHeight()))
  if not (x and y and w and h) then return "up" end
  local other = B.buttons[S.PAIR[b.inv]]
  if other and T.isOn(other.inv) then
    local ox, oy = other:GetCenter()
    ox, oy = tonumber(ox), tonumber(oy)
    if ox and oy and math.abs(ox - x) < SIZE and math.abs(oy - y) < SIZE * 6 then
      return x * s > w / 2 and "left" or "right"
    end
  end
  return y * s < h / 2 and "up" or "down"
end

-- Fill the flyout: a column, with more columns beside it if there are many.
function B.openFlyout(b)
  fly = fly or buildFlyout()
  local list = T.choices()
  fly.inv, fly.owner, fly.count, fly.away = b.inv, b, #list, 0
  local side = B.sideOf(b)
  fly.side = side
  local s = tonumber(b:GetScale()) or 1
  local cols = math.max(1, math.ceil(#list / PER_COL))
  local rows = math.max(1, math.min(#list, PER_COL))
  local step = CELL + GAP
  fly:SetScale(s)
  if #list == 0 then fly:SetSize(112, 24) else fly:SetSize(cols * step + GAP, rows * step + GAP) end
  fly.none:SetShown(#list == 0)
  fly:ClearAllPoints()
  if side == "up" then fly:SetPoint("BOTTOMLEFT", b, "TOPLEFT", 0, 4)
  elseif side == "left" then fly:SetPoint("TOPRIGHT", b, "TOPLEFT", -4, 0)
  elseif side == "right" then fly:SetPoint("TOPLEFT", b, "TOPRIGHT", 4, 0)
  else fly:SetPoint("TOPLEFT", b, "BOTTOMLEFT", 0, -4) end
  for i, e in ipairs(list) do
    local c = cell(i)
    c.entry = e
    c.over_ = nil
    c.icon:SetTexture(I.icon(e.link) or "Interface\\Icons\\INV_Misc_QuestionMark")
    local col, row = math.floor((i - 1) / PER_COL), (i - 1) % PER_COL
    c:ClearAllPoints()
    -- the first trinket is always the one nearest the button
    if side == "up" then c:SetPoint("BOTTOMLEFT", GAP + col * step, GAP + row * step)
    elseif side == "left" then c:SetPoint("TOPRIGHT", -GAP - col * step, -GAP - row * step)
    else c:SetPoint("TOPLEFT", GAP + col * step, -GAP - row * step) end
    c:Show()
  end
  for i = #list + 1, #fly.cells do fly.cells[i]:Hide() end
  fly:Show()
  B.drawFlyout()
end

function B.closeFlyout() if fly then fly:Hide() end end

----------------------------------------------------------------------
-- Keybind window
----------------------------------------------------------------------
local bind

local function takeKey(key)
  if key == "ESCAPE" then bind:Hide() return end
  local k = T.bindingOf(key)
  if not k or not allowed() then return end
  local other = bind.target
  local replaced
  if other then replaced = other.set(k) else replaced = T.setKey(bind.inv, k) end
  B.applyKeys()
  if IS.WeaponUI then IS.WeaponUI.apply() end
  if other and other.apply then other.apply() end
  IS:Print((other and (other.label or "Weapon button") or S.name(bind.inv)) .. " key: " .. k .. "." .. (replaced and (" It replaces \"" .. replaced .. "\" while the button is shown.") or ""))
  bind:Hide()
  B.refresh()
end

-- target: { name, set } for a key that isn't a trinket's
function B.askKey(inv, target)
  if not allowed() then return end
  if not bind then
    bind = CreateFrame("Button", "GearSwapperPlusTrinketBind", UIParent)
    bind:SetSize(300, 84)
    bind:SetPoint("CENTER", 0, 60)
    bind:SetFrameStrata("FULLSCREEN_DIALOG")
    local bg = bind:CreateTexture(nil, "BACKGROUND")
    bg:SetAllPoints()
    setColor(bg, C.bg)
    border(bind, C.accent)
    bind.title = text(bind, 14, C.white)
    bind.title:SetPoint("TOP", 0, -16)
    bind.sub = text(bind, 11, C.muted)
    bind.sub:SetPoint("TOP", 0, -40)
    bind.sub:SetText("Mouse buttons and wheel work with the\npointer over this box. Esc cancels.")
    bind:RegisterForClicks("AnyUp")
    bind:EnableMouseWheel(true)
    bind:SetScript("OnKeyDown", function(_, key) takeKey(key) end)
    bind:SetScript("OnClick", function(_, btn) takeKey(btn) end)
    bind:SetScript("OnMouseWheel", function(_, d) takeKey(d > 0 and "MOUSEWHEELUP" or "MOUSEWHEELDOWN") end)
  end
  bind.inv, bind.target = inv, target
  bind.title:SetText("Press a key for " .. (target and target.name or S.name(inv)))
  bind:EnableKeyboard(true)
  if bind.SetPropagateKeyboardInput then bind:SetPropagateKeyboardInput(false) end
  bind:Show()
end

-- Point the saved keys at the hidden buttons. In combat it waits (B.pending).
function B.applyKeys()
  if InCombatLockdown and InCombatLockdown() then B.pending = true return end
  if not B.keyOwner then return end
  ClearOverrideBindings(B.keyOwner)
  local o = T.opts()
  for _, inv in ipairs(T.SLOTS) do
    if o[inv].on and o[inv].key and B.buttons[inv] then
      SetOverrideBindingClick(B.keyOwner, true, o[inv].key, "GearSwapperPlusTrinketKey" .. inv, "LeftButton")
    end
  end
end

----------------------------------------------------------------------
-- Right-click menu
----------------------------------------------------------------------
function B.sideMenu(b)
  local o = T.opts()
  local opts = { { title = true, text = "Flyout Side" } }
  for _, s in ipairs(SIDES) do
    opts[#opts + 1] = { value = s[1], text = s[2], checked = (o.side or "auto") == s[1] }
  end
  IS.UI.openMenu(b, opts, function(v)
    o.side = v
    B.openFlyout(b)       -- show where it opens now
  end)
end

function B.menu(b)
  local UI, inv = IS.UI, b.inv
  local o = T.opts()
  B.closeFlyout()
  local opts = {
    { title = true, text = S.name(inv) },
    { value = "key", text = o[inv].key and ("Change Key (" .. o[inv].key .. ")...") or "Set a Key..." },
  }
  if o[inv].key then opts[#opts + 1] = { value = "nokey", text = "Remove Key" } end
  opts[#opts + 1] = { value = "off", text = "Hide This Button" }
  opts[#opts + 1] = { title = true, text = "Both Buttons" }
  opts[#opts + 1] = { value = "glow", text = "Glow When Ready", checked = o.glow, box = true }
  opts[#opts + 1] = { value = "combatGlow", text = "Glow Only in Combat", checked = o.combatGlow, box = true, disabled = not o.glow }
  opts[#opts + 1] = { value = "locked", text = "Lock Position", checked = o.locked, box = true }
  local side = SIDES[1][2]
  for _, s in ipairs(SIDES) do if s[1] == o.side then side = s[2] end end
  opts[#opts + 1] = { value = "side", text = "Flyout Side: " .. side .. "..." }
  opts[#opts + 1] = { title = true, text = "Size" }
  for _, s in ipairs(SIZES) do
    opts[#opts + 1] = { value = s[2], text = s[1], checked = math.abs(o.scale - s[2]) < 0.01 }
  end
  UI.openMenu(b, opts, function(v)
    if v == "glow" or v == "combatGlow" or v == "locked" then
      o[v] = not o[v]
      B.refresh()
      B.menu(b)
    elseif v == "key" then
      B.askKey(inv)
    elseif v == "side" then
      B.sideMenu(b)
    elseif allowed() then
      if v == "nokey" then
        T.setKey(inv, nil)
        B.applyKeys()
        B.refresh()
      elseif v == "off" then
        B.toggle(inv)
      elseif type(v) == "number" then
        for _, x in pairs(B.buttons) do if o[x.inv].x then savePlace(x) end end
        o.scale = v
        for _, x in pairs(B.buttons) do place(x) end
        B.menu(b)
      end
    end
  end)
end

----------------------------------------------------------------------
-- The buttons
----------------------------------------------------------------------
local function buttonTooltip(b)
  GameTooltip:SetOwner(b, "ANCHOR_NONE")
  if fly and fly:IsShown() and fly.side == "left" then GameTooltip:SetPoint("TOPLEFT", b, "TOPRIGHT", 6, 0)
  else GameTooltip:SetPoint("TOPRIGHT", b, "TOPLEFT", -6, 0) end
  if I.invLink(b.inv) then GameTooltip:SetInventoryItem("player", b.inv)
  else GameTooltip:AddLine(S.name(b.inv)) GameTooltip:AddLine("Empty", 1, 1, 1) end
  GameTooltip:AddLine(" ")
  if T.queued[b.inv] then
    GameTooltip:AddLine("Next: " .. I.name(T.queued[b.inv]), 1, 0.82, 0.2)
  end
  GameTooltip:AddLine("Click: Use." .. (T.opts().locked and "" or " Drag: Move.") .. " Right-Click: Options.", 0.6, 0.62, 0.66)
  GameTooltip:Show()
end

local function build(inv)
  -- the button you see: always acts on release, so a drag never uses the trinket
  local b = CreateFrame("Button", "GearSwapperPlusTrinket" .. inv, UIParent, "SecureActionButtonTemplate")
  b.inv = inv
  b:SetSize(SIZE, SIZE)
  b:SetFrameStrata("MEDIUM")
  b:SetMovable(true)
  b:SetClampedToScreen(true)
  b:SetAttribute("*type1", "macro")
  b:SetAttribute("*macrotext1", "/use " .. inv)
  b:SetAttribute("useOnKeyDown", false)
  b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
  b:RegisterForDrag("LeftButton")
  dress(b)

  -- our own texture (tools/glow.py): above the icon, below the key and time
  b.glow = b.over:CreateTexture(nil, "BACKGROUND")
  b.glow:SetTexture("Interface\\AddOns\\GearSwapperPlus\\Art\\glow")
  b.glow:SetVertexColor(C.glow[1], C.glow[2], C.glow[3])
  b.glow:SetPoint("CENTER")
  b.glow:SetSize(SIZE * 2, SIZE * 2)
  b.glow:Hide()

  b.key = text(b.over, 11, C.white)
  b.key:SetPoint("TOPRIGHT", -2, -3)
  b.next = b.over:CreateTexture(nil, "OVERLAY")     -- the trinket waiting to go on
  b.next:SetSize(17, 17)
  b.next:SetPoint("BOTTOMRIGHT", -2, 2)
  b.next:SetTexCoord(0.07, 0.93, 0.07, 0.93)
  b.nextEdge = b.over:CreateTexture(nil, "ARTWORK")
  b.nextEdge:SetPoint("TOPLEFT", b.next, "TOPLEFT", -1, 1)
  b.nextEdge:SetPoint("BOTTOMRIGHT", b.next, "BOTTOMRIGHT", 1, -1)
  setColor(b.nextEdge, C.gold)

  b:SetScript("PostClick", function(self, mouse)
    if mouse == "RightButton" then GameTooltip:Hide() B.menu(self) else T.pressed(self.inv) end
  end)
  b:SetScript("OnEnter", function(self)
    if self.moving then return end
    self.hover = true
    B.openFlyout(self)
    buttonTooltip(self)
    B.refresh()
  end)
  b:SetScript("OnLeave", function(self) self.hover = nil GameTooltip:Hide() B.refresh() end)
  b:SetScript("OnDragStart", function(self)
    if T.opts().locked or (InCombatLockdown and InCombatLockdown()) then return end
    B.closeFlyout()
    GameTooltip:Hide()
    self.moving = true
    self:StartMoving()
  end)
  b:SetScript("OnDragStop", stopMove)

  -- the button the key clicks: hidden, and follows the game's own
  -- "press on key down" setting like an action button does
  local k = CreateFrame("Button", "GearSwapperPlusTrinketKey" .. inv, UIParent, "SecureActionButtonTemplate")
  k:SetAttribute("type", "macro")
  k:SetAttribute("macrotext", "/use " .. inv)
  k:RegisterForClicks("AnyDown", "AnyUp")
  k:SetScript("PostClick", function() T.pressed(inv) B.refresh() end)
  b.keyButton = k

  place(b)
  return b
end

-- Show or hide the buttons to match the settings. In combat it waits.
function B.apply()
  if not IS.char then return end
  if InCombatLockdown and InCombatLockdown() then B.pending = true return end
  B.pending = false
  B.keyOwner = B.keyOwner or CreateFrame("Frame")
  for _, inv in ipairs(T.SLOTS) do
    if T.isOn(inv) then
      B.buttons[inv] = B.buttons[inv] or build(inv)
      B.buttons[inv]:Show()
    elseif B.buttons[inv] then
      T.queued[inv] = nil
      B.buttons[inv]:Hide()
    end
  end
  B.applyKeys()
  B.driver:SetShown(T.anyOn())
  if not T.anyOn() then B.closeFlyout() end
  B.refresh()
end

function B.toggle(inv)
  if not allowed() then return end
  local p = T.opts()[inv]
  p.on = not p.on
  B.apply()
  IS:Print(S.name(inv) .. (p.on and " button shown. Drag it anywhere, right-click it for a key and options."
    or " button hidden. Alt-Click the slot to bring it back."))
end

function B.setAll(on)
  if not allowed() then return end
  for _, inv in ipairs(T.SLOTS) do T.opts()[inv].on = on and true or false end
  B.apply()
end

local scratch = {}
function B.refresh()
  if not IS.char then return end
  for _, inv in ipairs(T.SLOTS) do
    local b = B.buttons[inv]
    if b and T.isOn(inv) then
      local st = T.state(inv, scratch)
      local icon = st.link and I.icon(st.link) or (S.byId[inv].emptyTexture or EMPTY)
      if b.iconNow ~= icon then b.iconNow = icon b.icon:SetTexture(icon) end
      showCooldown(b, st.start, st.dur)
      b.glowing = T.glows(st)
      b.glow:SetShown(b.glowing)
      recolor(b.edges, b.hover and C.accent or b.glowing and C.gold or C.line)
      b.key:SetText(T.shortKey(T.opts()[inv].key))
      local q = T.queued[inv]
      b.next:SetShown(q ~= nil)
      b.nextEdge:SetShown(q ~= nil)
      if q then b.next:SetTexture(I.icon(I.refItem(q)) or EMPTY) end
    end
  end
  B.drawFlyout()
end

----------------------------------------------------------------------
-- Upkeep: glow pulse, cooldown text, closing the flyout
----------------------------------------------------------------------
B.driver = CreateFrame("Frame")
B.driver:Hide()
local since, clock = 0, 0
B.driver:SetScript("OnUpdate", function(_, dt)
  dt = tonumber(dt) or 0
  clock, since = clock + dt, since + dt
  local alpha = 0.85 + 0.15 * math.sin(clock * 4)
  for _, b in pairs(B.buttons) do if b.glowing then b.glow:SetAlpha(alpha) end end
  if since < 0.1 then return end
  local step = since
  since = 0
  if fly and fly:IsShown() then
    -- the 4s bridge the gap between the button and the flyout
    if fly:IsMouseOver(4, -4, -4, 4) or fly.owner:IsMouseOver() then fly.away = 0
    else
      fly.away = (fly.away or 0) + step
      if fly.away > 0.25 then fly:Hide() end
    end
  end
  T.flush()
  B.refresh()
end)

-- Alt-Click on the character sheet's trinket and main hand slots. The game passes
-- a modified click on to every addon that listens (loot addons open a roll for the
-- item), and that can't be stopped from a hook. So while Alt is down a frame of
-- ours lies over those slots and takes the click before the game sees it. Nothing
-- of the game's is changed, and without Alt the slots work as always.
local covers = {}
B.covers = covers
local function alt() return IsAltKeyDown ~= nil and IsAltKeyDown() and true or false end

local function cover(slot, inv, onClick, hint)
  local c = CreateFrame("Button", nil, slot)
  c:SetAllPoints(slot)
  c:SetFrameLevel((tonumber(slot:GetFrameLevel()) or 1) + 20)
  c:RegisterForClicks("LeftButtonUp")
  -- (a protected call in combat; without it only Alt + right-click does nothing)
  if c.SetPassThroughButtons and not (InCombatLockdown and InCombatLockdown()) then pcall(c.SetPassThroughButtons, c, "RightButton") end
  c:SetScript("OnClick", onClick)
  c:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    if not (GameTooltip.SetInventoryItem and GameTooltip:SetInventoryItem("player", inv)) then GameTooltip:SetText(IS.Slots.name(inv)) end
    GameTooltip:AddLine(hint, 0.6, 0.62, 0.66)
    GameTooltip:Show()
  end)
  c:SetScript("OnLeave", function() GameTooltip:Hide() end)
  -- Alt+Tab: the game never hears that Alt was let go
  c:SetScript("OnUpdate", function(self) if not alt() then self:Hide() end end)
  c:SetShown(alt())
  covers[inv] = c
end

local SHEET = {
  [13] = { "CharacterTrinket0Slot", function() B.toggle(13) end, "Alt-Click: Show or hide its on-screen button." },
  [14] = { "CharacterTrinket1Slot", function() B.toggle(14) end, "Alt-Click: Show or hide its on-screen button." },
  [16] = { "CharacterMainHandSlot", function() IS.WeaponUI.toggleSetup() end, "Alt-Click: Set up the weapon button." },
}
function B.onAlt() for _, c in pairs(covers) do c:SetShown(alt()) end end
function B.hookSheet()
  for inv, s in pairs(SHEET) do
    local slot = _G[s[1]]
    if slot and not covers[inv] then cover(slot, inv, s[2], s[3]) end
  end
end

local ev = CreateFrame("Frame")
for _, e in ipairs({ "PLAYER_LOGIN", "ADDON_LOADED", "PLAYER_REGEN_DISABLED", "PLAYER_REGEN_ENABLED",
                     "PLAYER_EQUIPMENT_CHANGED", "BAG_UPDATE_DELAYED", "MODIFIER_STATE_CHANGED" }) do
  pcall(ev.RegisterEvent, ev, e)
end
ev:SetScript("OnEvent", function(_, event)
  if event == "MODIFIER_STATE_CHANGED" then
    B.onAlt()
  elseif event == "PLAYER_LOGIN" then
    if not IS.char then IS:InitDB() end
    B.hookSheet()
    B.apply()
  elseif not IS.char then
    return
  elseif event == "ADDON_LOADED" then
    B.hookSheet()
  elseif event == "PLAYER_REGEN_DISABLED" then
    -- last moment protected frames can still be let go of
    for _, b in pairs(B.buttons) do stopMove(b) end
    if bind then bind:Hide() end
  elseif event == "PLAYER_REGEN_ENABLED" then
    if B.pending then B.apply() end
    T.flush()
    B.refresh()
  elseif fly and fly:IsShown() and event == "BAG_UPDATE_DELAYED" then
    B.openFlyout(fly.owner)
  else
    B.refresh()
  end
end)
