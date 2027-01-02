-- UI/WeaponButton.lua: one on-screen button that swaps between your situational
-- and normal weapon, and its setup window (/gsw weapon). The big icon is the weapon
-- you wear, the small one what it swaps to. When it lights up: see Weapons.lua.
--
-- The button is secure, so anything about it only changes out of combat.
local _, IS = ...
IS = IS or {}

local U = {}
IS.WeaponUI = U

local W, I, S, B = IS.Weapons, IS.Items, IS.Slots, IS.TrinketUI
local K = B.kit
local C, setColor, border, recolor, text, allowed = K.C, K.setColor, K.border, K.recolor, K.text, K.allowed

local SIZE = 40
local QUESTION = "Interface\\Icons\\INV_Misc_QuestionMark"
local SIZES = { { "Small", 0.8 }, { "Normal", 1 }, { "Large", 1.3 }, { "Extra Large", 1.6 } }
local BTN, BTN_HI = { 0.15, 0.16, 0.20, 1 }, { 0.22, 0.25, 0.31, 1 }

local function inCombat() return InCombatLockdown and InCombatLockdown() end

----------------------------------------------------------------------
-- The button
----------------------------------------------------------------------
local function place(b)
  local o = W.opts()
  b:SetScale(o.scale)
  b:ClearAllPoints()
  if o.x and o.y then b:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", o.x / o.scale, o.y / o.scale)
  else b:SetPoint("CENTER", UIParent, "CENTER", 0, -170 / o.scale) end
end

local function stopMove(b)
  if not b.moving then return end
  b.moving = nil
  b:StopMovingOrSizing()
  local s, left, top = tonumber(b:GetScale()) or 1, tonumber(b:GetLeft()), tonumber(b:GetTop())
  if left and top then
    local o = W.opts()
    o.x, o.y = left * s, top * s
  end
end

local function tooltip(b)
  GameTooltip:SetOwner(b, "ANCHOR_NONE")
  GameTooltip:SetPoint("TOPRIGHT", b, "TOPLEFT", -6, 0)
  if not W.ready() then
    GameTooltip:AddLine("Weapon Button")
    GameTooltip:AddLine("Click to pick your two weapons.", 1, 1, 1)
  else
    local o, to = W.opts(), W.target()
    GameTooltip:AddLine(not b.carried and "Nothing to Swap To" or to == "regen" and "Swap to Situational Weapon" or "Swap to Normal Weapon")
    GameTooltip:AddLine(I.name(o[to].mh), 1, 1, 1)
    if o[to].oh then GameTooltip:AddLine(I.name(o[to].oh), 1, 1, 1) end
    if not b.carried then GameTooltip:AddLine("Not in your bags.", 0.95, 0.4, 0.4) end
    GameTooltip:AddLine(" ")
    GameTooltip:AddLine("Lights up at " .. W.ruleText(o.low) .. ", and at " .. W.ruleText(o.high) .. " to swap back.", 0.6, 0.62, 0.66)
    GameTooltip:AddLine("Click: Swap." .. (o.locked and "" or " Drag: Move.") .. " Right-Click: Options.", 0.6, 0.62, 0.66)
  end
  GameTooltip:Show()
end

local function build()
  -- the protected part both buttons share: which set comes next
  local head = CreateFrame("Frame", "GearSwapperPlusWeaponHeader", UIParent, "SecureHandlerBaseTemplate")
  U.header = head

  local b = CreateFrame("Button", "GearSwapperPlusWeapon", UIParent, "SecureActionButtonTemplate")
  b:SetSize(SIZE, SIZE)
  b:SetFrameStrata("MEDIUM")
  b:SetMovable(true)
  b:SetClampedToScreen(true)
  b:SetAttribute("useOnKeyDown", false)
  b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
  b:RegisterForDrag("LeftButton")
  K.dress(b)

  -- the glow has its own frame: its alpha may be a number only the game can read
  local g = CreateFrame("Frame", nil, b)
  g:SetAllPoints()
  g:SetFrameLevel((tonumber(b.cd:GetFrameLevel()) or 1) + 1)
  g:EnableMouse(false)
  g:SetAlpha(0)
  g.tex = g:CreateTexture(nil, "BACKGROUND")
  g.tex:SetTexture("Interface\\AddOns\\GearSwapperPlus\\Art\\glow")
  g.tex:SetVertexColor(C.glow[1], C.glow[2], C.glow[3])
  g.tex:SetPoint("CENTER")
  g.tex:SetSize(SIZE * 2, SIZE * 2)
  border(g, C.gold)
  b.glow = g

  b.key = text(b.over, 11, C.white)
  b.key:SetPoint("TOPRIGHT", -2, -3)
  b.next = b.over:CreateTexture(nil, "OVERLAY")
  b.next:SetSize(16, 16)
  b.next:SetPoint("BOTTOMRIGHT", -2, 2)
  b.next:SetTexCoord(0.07, 0.93, 0.07, 0.93)
  b.nextEdge = b.over:CreateTexture(nil, "ARTWORK")
  b.nextEdge:SetPoint("TOPLEFT", b.next, "TOPLEFT", -1, 1)
  b.nextEdge:SetPoint("BOTTOMRIGHT", b.next, "BOTTOMRIGHT", 1, -1)
  setColor(b.nextEdge, C.accent)

  b:SetScript("PostClick", function(self, mouse)
    if mouse == "RightButton" then GameTooltip:Hide() U.menu(self)
    elseif not W.ready() then U.open() end
  end)
  b:SetScript("OnEnter", function(self) if not self.moving then recolor(self.edges, C.accent) tooltip(self) end end)
  b:SetScript("OnLeave", function(self) recolor(self.edges, C.line) GameTooltip:Hide() end)
  b:SetScript("OnDragStart", function(self)
    if W.opts().locked or inCombat() then return end
    GameTooltip:Hide()
    self.moving = true
    self:StartMoving()
  end)
  b:SetScript("OnDragStop", stopMove)

  -- the button the key clicks. Once per press, on the way down.
  local k = CreateFrame("Button", "GearSwapperPlusWeaponKey", UIParent, "SecureActionButtonTemplate")
  k:SetAttribute("useOnKeyDown", true)
  k:RegisterForClicks("AnyDown")
  b.keyButton = k

  head:WrapScript(b, "OnClick", W.SNIPPET)
  head:WrapScript(k, "OnClick", W.SNIPPET)
  U.button = b
  place(b)
end

-- Tell the protected part what's worn. Only possible out of combat.
local function syncSide()
  if U.header and not inCombat() then U.header:SetAttribute("side", W.other(W.target())) end
end

-- Match the settings. In combat it waits.
function U.apply()
  if not IS.char then return end
  if inCombat() then U.pending = true return end
  U.pending = false
  local o = W.opts()
  if o.on and not U.button then build() end
  if not U.button then return end
  W.notePoisons()
  for _, which in ipairs({ "regen", "heal" }) do
    local m = W.ready() and W.macro(which) or nil
    for _, x in ipairs({ U.button, U.button.keyButton }) do
      x:SetAttribute("type-" .. which, m and "macro" or nil)
      x:SetAttribute("macrotext-" .. which, m)
    end
  end
  U.header:SetAttribute("detect", W.detect())
  syncSide()
  U.button:SetShown(o.on and true or false)
  U.driver:SetShown(o.on and true or false)
  ClearOverrideBindings(U.header)
  if o.on and o.key then SetOverrideBindingClick(U.header, true, o.key, "GearSwapperPlusWeaponKey", "LeftButton") end
  U.refresh()
end

function U.setShown(on)
  if not allowed() then return end
  W.opts().on = on and true or false
  U.apply()
  if on and not W.ready() then U.open() end
end

-- Icons, key text and whether the weapon is with you: after gear, bag or setting changes.
function U.refresh()
  local b = U.button
  if b and W.opts().on then
    local o, to = W.opts(), W.target()
    b.carried, b.to = W.carried(to), to
    local ready, link = W.ready(), I.invLink(16)
    local slot = S.byId[16]
    -- a question mark until both weapons are picked
    b.icon:SetTexture(ready and (link and I.icon(link) or not link and slot and slot.emptyTexture) or QUESTION)
    -- the small icon only shows a weapon you can swap to now
    b.next:SetShown(ready and b.carried)
    b.nextEdge:SetShown(ready and b.carried)
    if ready and b.carried then b.next:SetTexture(I.icon(I.refItem(o[to].mh)) or QUESTION) end
    b.key:SetText(IS.Trinkets.shortKey(o.key))
    U.glow()
  end
  if U.frame and U.frame:IsShown() then U.draw() end
end

function U.glow()
  local b = U.button
  if b then b.glow:SetAlpha(W.glow(b.carried, b.to)) end
end

U.driver = CreateFrame("Frame")
U.driver:Hide()
local since, clock = 0, 0
U.driver:SetScript("OnUpdate", function(_, dt)
  dt = tonumber(dt) or 0
  clock, since = clock + dt, since + dt
  if U.button then U.button.glow.tex:SetAlpha(0.85 + 0.15 * math.sin(clock * 4)) end
  if since < 0.1 then return end
  since = 0
  U.glow()
end)

----------------------------------------------------------------------
-- Right-click menu
----------------------------------------------------------------------
function U.menu(b)
  local o = W.opts()
  local opts = {
    { title = true, text = "Weapon Button" },
    { value = "setup", text = "Set Up..." },
    { value = "locked", text = "Lock Position", checked = o.locked, box = true },
    { value = "off", text = "Hide This Button" },
    { title = true, text = "Size" },
  }
  for _, s in ipairs(SIZES) do opts[#opts + 1] = { value = s[2], text = s[1], checked = math.abs(o.scale - s[2]) < 0.01 } end
  IS.UI.openMenu(b, opts, function(v)
    if v == "setup" then U.open()
    elseif v == "locked" then o.locked = not o.locked U.menu(b)
    elseif v == "off" then
      if not allowed() then return end
      U.setShown(false)
      IS:Print("weapon button hidden. /gsw weapon brings it back.")
    elseif type(v) == "number" and allowed() then
      o.scale = v
      place(b)
      U.menu(b)
    end
  end)
end

----------------------------------------------------------------------
-- Setup window
----------------------------------------------------------------------
local ROW, WIDTH = 42, 560

local function control(parent, w, onClick)
  local b = CreateFrame("Button", nil, parent)
  b:SetSize(w, 26)
  b.bg = b:CreateTexture(nil, "BACKGROUND")
  b.bg:SetAllPoints()
  setColor(b.bg, BTN)
  b.edges = border(b, C.line)
  b.text = text(b, 12, C.white)
  b.text:SetPoint("LEFT", 8, 0)
  b.text:SetPoint("RIGHT", -8, 0)
  b.text:SetJustifyH("LEFT")
  if b.text.SetWordWrap then b.text:SetWordWrap(false) end
  b:SetScript("OnEnter", function(self)
    setColor(self.bg, BTN_HI)
    if self.link then
      GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
      GameTooltip:SetHyperlink(self.link)
      GameTooltip:Show()
    end
  end)
  b:SetScript("OnLeave", function(self) setColor(self.bg, BTN) GameTooltip:Hide() end)
  b:SetScript("OnClick", onClick)
  return b
end

local function tick(parent, onClick)
  local b = control(parent, 26, onClick)
  b.mark = b:CreateTexture(nil, "ARTWORK")
  b.mark:SetPoint("TOPLEFT", 6, -6)
  b.mark:SetPoint("BOTTOMRIGHT", -6, 6)
  setColor(b.mark, { 0.40, 0.85, 0.45, 1 })
  return b
end

-- the button for one weapon: icon, coloured name, click for a list
local function picker(parent, w, which, hand)
  local b
  b = control(parent, w, function(self)
    if not allowed() then return end
    local opts = { { title = true, text = hand == "mh" and "Main Hand" or "Off Hand" } }
    if hand == "oh" then opts[2] = { value = "none", text = "Nothing", checked = W.opts()[which].oh == nil } end
    local cur = W.opts()[which][hand]
    for _, e in ipairs(W.choices(hand == "mh" and 16 or 17)) do
      local r, g, bl = I.color(I.ref(e.link))
      local name = I.plainName(I.ref(e.link)) or ("Item " .. e.id)
      if r then name = string.format("|cff%02x%02x%02x%s|r", r * 255 + 0.5, g * 255 + 0.5, bl * 255 + 0.5, name) end
      opts[#opts + 1] = { value = I.ref(e.link), text = name, link = e.link, checked = cur ~= nil and cur.id == e.id }
    end
    if #opts == 1 then opts[2] = { text = "No weapons in your bags", disabled = true } end
    IS.UI.openMenu(self, opts, function(v)
      if not W.setItem(which, hand, v ~= "none" and v or nil) then
        IS:Print("that's already your other weapon. Pick a different one.")
        return
      end
      U.apply()
      U.draw()
    end)
  end)
  b.icon = b:CreateTexture(nil, "ARTWORK")
  b.icon:SetSize(20, 20)
  b.icon:SetPoint("LEFT", 3, 0)
  b.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
  b.text:SetPoint("LEFT", 29, 0)
  function b:Draw()
    local ref, set = W.opts()[which][hand], W.opts()[which]
    local two = hand == "oh" and W.isTwoHand(set.mh)
    self:SetShown(not two)
    self.link = ref and ref.link
    local missing = ref ~= nil and not W.has(ref)
    self.icon:SetTexture(ref and I.icon(I.refItem(ref)) or "Interface\\PaperDoll\\UI-Backpack-EmptySlot")
    self.icon:SetDesaturated(missing)
    self.text:SetText(ref and ((missing and "Not with you: " or "") .. (I.plainName(ref) or "?")) or (hand == "mh" and "Pick a weapon..." or "Off hand (optional)"))
    local r, g, bl = I.color(ref)
    if missing then r, g, bl = 0.95, 0.40, 0.40
    elseif not ref then r, g, bl = C.muted[1], C.muted[2], C.muted[3] end
    self.text:SetTextColor(r or 1, g or 1, bl or 1)
  end
  return b
end

-- a small text box over a control: Enter saves, Esc cancels
local function ask(anchor, start, save)
  local e = U.frame.edit
  e.save = save
  e:ClearAllPoints()
  e:SetAllPoints(anchor)
  e:SetText(start or "")
  e:Show()
  e:SetFocus()
  if e.HighlightText then e:HighlightText() end
end

local function percent(parent, get, set, flat)
  return control(parent, 70, function(self)
    local opts = {}
    local plain = flat and flat()
    for v = 5, plain and 100 or 95, 5 do opts[#opts + 1] = { value = v, text = v .. (plain and "" or "%"), checked = get() == v } end
    table.insert(opts, 1, { value = "type", text = "Type a Number..." })
    IS.UI.openMenu(self, opts, function(v)
      if v == "type" then ask(self, tostring(get()), function(t) set((t:gsub("%%", ""))) U.refresh() end)
      else set(v) U.refresh() end
    end)
  end)
end

-- one rule: [Mana] [below] [20%]
local function rule(parent, key)
  local g = {}
  local function r() return W.opts()[key] end
  g.pct = percent(parent, function() return r().pct end, function(v) W.setPct(r(), v) end, function() return W.isFlat(r().res) end)
  g.pct:SetPoint("RIGHT", parent, "RIGHT", -13, 0)
  g.dir = control(parent, 70, function() r().dir = r().dir == "below" and "above" or "below" U.refresh() end)
  g.dir:SetPoint("RIGHT", g.pct, "LEFT", -6, 0)
  g.res = control(parent, 110, function(self)
    local opts = {}
    for _, x in ipairs(W.RESOURCES) do opts[#opts + 1] = { value = x.value, text = x.text, checked = r().res == x.value } end
    IS.UI.openMenu(self, opts, function(v) r().res = v W.setPct(r(), r().pct) U.refresh() end)
  end)
  g.res:SetPoint("RIGHT", g.dir, "LEFT", -6, 0)
  function g:Draw()
    self.res.text:SetText(W.resText(r().res))
    self.dir.text:SetText(r().dir)
    self.pct.text:SetText(W.numText(r()))
  end
  return g
end

function U.spellMenu(anchor)
  local f, opts = U.frame, { { title = true, text = "Your Spells (click to remove)" } }
  local list = W.opts().spells
  for _, s in ipairs(list) do opts[#opts + 1] = { value = { off = s }, text = s, checked = true } end
  if #list == 0 then opts[#opts + 1] = { text = "None yet", disabled = true } end
  local head
  for _, s in ipairs(W.recent) do
    if not W.spellIndex(s) then
      if not head then head = true opts[#opts + 1] = { title = true, text = "You Just Cast (click to add)" } end
      opts[#opts + 1] = { value = { on = s }, text = s }
    end
  end
  opts[#opts + 1] = { title = true, text = "Another One" }
  opts[#opts + 1] = { value = "type", text = "Type a Name..." }
  IS.UI.openMenu(anchor, opts, function(v)
    if v == "type" then
      ask(f.spells, "", function(t) W.addSpell(t) end)
      return
    end
    if v.off then W.removeSpell(v.off) else W.addSpell(v.on) end
    U.draw()
    U.spellMenu(anchor)
  end)
end

local function askKey()
  B.askKey(nil, {
    name = "the Weapon Button",
    set = W.setKey,
  })
end

local function buildSetup()
  local f = CreateFrame("Frame", "GearSwapperPlusWeaponSetup", UIParent)
  f:SetFrameStrata("DIALOG")
  f:SetPoint("CENTER", 0, 40)
  f:SetClampedToScreen(true)
  f:EnableMouse(true)
  f:SetMovable(true)
  f:RegisterForDrag("LeftButton")
  f:SetScript("OnDragStart", f.StartMoving)
  f:SetScript("OnDragStop", f.StopMovingOrSizing)
  local bg = f:CreateTexture(nil, "BACKGROUND")
  bg:SetAllPoints()
  setColor(bg, C.bg)
  border(f, C.accent)
  local title = text(f, 15, C.accent)
  title:SetPoint("TOPLEFT", 14, -12)
  title:SetText("Weapon Button")
  local x = control(f, 26, function() f:Hide() end)
  x:SetPoint("TOPRIGHT", -7, -7)
  x.text:SetText("x")
  x.text:SetJustifyH("CENTER")

  local y = 40
  local function row(name, desc)
    local r = CreateFrame("Frame", nil, f)
    r:SetPoint("TOPLEFT", 1, -y)
    r:SetPoint("TOPRIGHT", -1, -y)
    r:SetHeight(ROW)
    local ln = r:CreateTexture(nil, "ARTWORK")
    setColor(ln, C.line)
    ln:SetPoint("TOPLEFT")
    ln:SetPoint("TOPRIGHT")
    ln:SetHeight(1)
    local n = text(r, 13, C.white)
    n:SetPoint("TOPLEFT", 13, -8)
    n:SetJustifyH("LEFT")
    n:SetText(name)
    local d = text(r, 11, C.muted)
    d:SetPoint("TOPLEFT", 13, -24)
    d:SetJustifyH("LEFT")
    d:SetText(desc)
    y = y + ROW
    return r
  end
  local function right(r, w) w:SetPoint("RIGHT", r, "RIGHT", -13, 0) return w end

  local r = row("Show the weapon button", "Drag it anywhere. Works in and out of combat.")
  f.on = right(r, tick(r, function() U.setShown(not W.opts().on) U.draw() end))
  f.pick = {}
  for _, s in ipairs({ { "regen", "Situational weapon", "Such as spirit, or a shield" }, { "heal", "Normal weapon", "The one you usually wear" } }) do
    r = row(s[2], s[3])
    local oh = right(r, picker(r, 150, s[1], "oh"))
    local mh = picker(r, 190, s[1], "mh")
    mh:SetPoint("RIGHT", r, "RIGHT", -13 - 150 - 6, 0)
    f.pick[#f.pick + 1] = mh
    f.pick[#f.pick + 1] = oh
  end
  r = row("Light up for the situational one", "Click each box to change it")
  f.low = rule(r, "low")
  r = row("Light up to swap back", "To your normal weapon")
  f.high = rule(r, "high")
  f.evo = false
  if W.isMage() then
    r = row("Sooner while Evocation is ready", "Swap first, then cast it. Light up at mana below")
    f.evo = right(r, percent(r, function() return W.opts().evo end, function(v)
      local x = { pct = W.opts().evo }
      if W.setPct(x, v) then W.opts().evo = x.pct end
    end))
  end
  r = row("Also light up after these spells", "When you cast one yourself, for this long")
  f.spells = right(r, control(r, 190, function(self) U.spellMenu(self) end))
  f.secs = control(r, 60, function(self)
    local o, opts = W.opts(), {}
    for _, v in ipairs({ 5, 10, 15, 20, 30, 45, 60 }) do opts[#opts + 1] = { value = v, text = v .. " seconds", checked = o.secs == v } end
    IS.UI.openMenu(self, opts, function(v) o.secs = v U.draw() end)
  end)
  f.secs:SetPoint("RIGHT", f.spells, "LEFT", -6, 0)
  local e = CreateFrame("EditBox", nil, f)
  e:SetFrameLevel((tonumber(f.spells:GetFrameLevel()) or 1) + 5)
  e:SetAutoFocus(false)
  e:SetFont(STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF", 12, "")
  e:SetTextInsets(8, 8, 0, 0)
  e:SetMaxLetters(60)
  local eb = e:CreateTexture(nil, "BACKGROUND")
  eb:SetAllPoints()
  setColor(eb, C.bg)
  border(e, C.accent)
  e:SetScript("OnEnterPressed", function(self) if self.save then self.save(self:GetText() or "") end self:Hide() U.draw() end)
  e:SetScript("OnEscapePressed", function(self) self:Hide() end)
  e:SetScript("OnEditFocusLost", function(self) self:Hide() end)
  e:Hide()
  f.edit = e
  r = row("Glow only in combat", "Off: it also lights up between fights")
  f.combat = right(r, tick(r, function() local o = W.opts() o.combatOnly = not o.combatOnly U.refresh() end))
  r = row("Key", "One key swaps back and forth. Right-click removes it.")
  f.key = right(r, control(r, 120, nil))
  f.key.text:SetJustifyH("CENTER")
  f.key:RegisterForClicks("LeftButtonUp", "RightButtonUp")
  f.key:SetScript("OnClick", function(_, mouse)
    if not allowed() then return end
    if mouse == "RightButton" then W.setKey(nil) U.apply() U.draw() else askKey() end
  end)
  local note = text(f, 11, C.muted)
  note:SetPoint("TOPLEFT", 14, -(y + 9))
  note:SetPoint("RIGHT", -14, 0)
  note:SetJustifyH("LEFT")
  f.note = note
  f:SetSize(WIDTH, y + 46)
  if UISpecialFrames then table.insert(UISpecialFrames, "GearSwapperPlusWeaponSetup") end
  f:Hide()
  U.frame = f
end

function U.draw()
  local f, o = U.frame, W.opts()
  if not f then return end
  f.on.mark:SetShown(o.on and true or false)
  f.combat.mark:SetShown(o.combatOnly and true or false)
  for _, p in ipairs(f.pick) do p:Draw() end
  f.low:Draw()
  f.high:Draw()
  if f.evo then f.evo.text:SetText(o.evo .. "%") end
  f.secs.text:SetText(o.secs .. "s")
  local bad = W.overlap()
  local nc = bad and { 0.95, 0.40, 0.40 } or C.muted
  f.note:SetTextColor(nc[1], nc[2], nc[3])
  f.note:SetText(bad and "These two levels overlap, so the button would stay lit after a swap and ask you to swap straight back.\nLeave a gap between them, such as below 20% and above 50%."
    or "The game only lets you swap weapons in combat yourself, so the button lights up and you press it.\nEach swap in combat costs a global cooldown.")
  f.spells.text:SetText(#o.spells > 0 and table.concat(o.spells, ", ") or "Add a spell...")
  f.key.text:SetText(o.key or "Set a key...")
end

function U.open()
  if not U.frame then buildSetup() end
  local o = W.opts()
  -- first time: what you hold now is the healing weapon
  if not o.heal.mh and not o.regen.mh and I.invLink(16) then
    W.setItem("heal", "mh", I.ref(I.invLink(16)))
    if I.invLink(17) then W.setItem("heal", "oh", I.ref(I.invLink(17))) end
  end
  U.draw()
  U.frame:Show()
  if U.frame.Raise then U.frame:Raise() end
end

function U.toggleSetup()
  if U.frame and U.frame:IsShown() then U.frame:Hide() else U.open() end
end

----------------------------------------------------------------------
-- Events
----------------------------------------------------------------------
local ev = CreateFrame("Frame")
for _, e in ipairs({ "PLAYER_LOGIN", "PLAYER_REGEN_DISABLED", "PLAYER_REGEN_ENABLED", "PLAYER_EQUIPMENT_CHANGED", "BAG_UPDATE_DELAYED" }) do
  pcall(ev.RegisterEvent, ev, e)
end
for _, e in ipairs({ "UNIT_SPELLCAST_SENT", "UNIT_SPELLCAST_SUCCEEDED" }) do
  if ev.RegisterUnitEvent then pcall(ev.RegisterUnitEvent, ev, e, "player") end
end
ev:SetScript("OnEvent", function(_, event, a1, a2, a3)
  if not IS.char then
    if event ~= "PLAYER_LOGIN" then return end
    IS:InitDB()
  end
  if event == "UNIT_SPELLCAST_SENT" then W.onSent(a2)
  elseif event == "UNIT_SPELLCAST_SUCCEEDED" then W.onCast(a3)
  elseif event == "PLAYER_LOGIN" then
    U.apply()
  elseif event == "PLAYER_REGEN_DISABLED" then
    if U.button then stopMove(U.button) end
    syncSide()
  else
    -- bag positions in the macros (copies of one weapon): read again whenever gear or bags change
    if inCombat() then U.pending = true
    elseif U.pending or (U.button and event ~= "PLAYER_REGEN_ENABLED") then U.apply() end
    syncSide()
    U.refresh()
  end
end)
