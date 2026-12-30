-- UI/Tour.lua: a short guided tour of the window for new players.
-- A welcome card once per account, 3 seconds after the first login with the
-- addon (waits out combat). Each step dims the window except one part, which
-- glows, with a card beside it: Back, Next, Skip Tour. /gsw tour and the
-- window's Options menu start it again.
local _, IS = ...
IS = IS or {}

local T = {}
IS.Tour = T

local FONT = STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF"
local CARD_W, WELCOME_W, PAD = 340, 420, 18

local C = {
  bg     = { 0.06, 0.07, 0.09, 0.98 },
  head   = { 0.08, 0.11, 0.14, 1 },
  edge   = { 0.31, 0.76, 0.97, 1 },
  dim    = { 0, 0, 0, 0.6 },
  btn    = { 0.15, 0.16, 0.20, 1 },
  btnHi  = { 0.22, 0.25, 0.31, 1 },
  btnLine = { 0.22, 0.24, 0.29, 1 },
  primary = { 0.09, 0.19, 0.25, 1 },
  off    = { 0.22, 0.24, 0.29, 1 },
  muted  = { 0.60, 0.62, 0.65, 1 },
  text   = { 0.92, 0.92, 0.92, 1 },
  gold   = { 1.00, 0.82, 0.20, 1 },
}

T.EXAMPLE = "Example Rule"

----------------------------------------------------------------------
-- Steps
----------------------------------------------------------------------
local function UIf() return IS.UI and IS.UI.frame end
local function hasRules() return IS.char and #IS.char.rules > 0 end

local function selectSet()
  IS.UI.sel = "base:" .. IS.Specs.active()
  IS.UI:Refresh()
end

-- A rule to show steps 3 and 4 on: the selected one, else the first, else a
-- new "Example Rule" with the Mounted condition (no items, so it does nothing).
function T.ensureRule()
  local sel = IS.Rules.get(IS.UI.sel)
  if not sel then
    sel = IS.char.rules[1]
    if not sel then
      sel = IS.Rules.new(T.EXAMPLE)
      IS.Rules.addCondition(sel, "mounted")
      T.madeExample = sel.id
    end
  end
  IS.UI.sel = sel.id
  IS.UI:Refresh()
  return sel
end

local function slotsOf(f, list)
  local out = {}
  for _, inv in ipairs(list) do out[#out + 1] = f.slots[inv] end
  return out
end

T.STEPS = {
  { title = "Talent sets: your normal gear",
    text = "Each talent spec has a set: the gear you wear when no rule says otherwise.",
    sub = "We saved what you're wearing now. Switch spec and that spec's set goes on.",
    before = selectSet,
    targets = function(f)
      local out = {}
      for i = 1, 1 + IS.Specs.count() do out[#out + 1] = f.listRows[i] end
      return out
    end },
  { title = "Rules: gear for a situation",
    text = "A rule says what to wear and when. Click |cff4fc2f7New|r, then |cff4fc2f7New Rule|r.",
    sub = function() return hasRules() and "Press Next to see your rule." or "Or press Next and we'll make an example rule for you to try." end,
    before = function() if not IS.Rules.get(IS.UI.sel) then selectSet() end end,
    targets = function(f) return { f.newBtn } end },
  { title = "When it applies",
    text = "|cff4fc2f7Add Condition|r: Mounted, a dungeon, a biome and more. ALL or ANY decides how several combine.",
    sub = "A green dot means that line is true right now.",
    before = function() T.ensureRule() end,
    targets = function(f) return { f.whenLabel, f.whenHint, f.addCondBtn } end },
  { title = "What to wear",
    text = "Click a slot and pick an item from your bags, or drop an item on it.",
    sub = "Slots you leave empty keep your talent set's gear.",
    before = function() T.ensureRule() end,
    targets = function(f) local out = {} for _, b in pairs(f.slots) do out[#out + 1] = b end return out end },
  { title = "The top rule wins",
    text = "When two rules want the same slot, the higher one wins. |cff4fc2f7Drag|r a rule up or down the list to move it, or use |cff4fc2f7Up|r and |cff4fc2f7Down|r.",
    sub = "Put small rules (one trinket) above big ones.",
    targets = function(f) return { f.listPanel, f.newBtn, f.downBtn } end },
  { title = "Here Now",
    text = "Where you are, your biomes and what the conditions see.",
    sub = "A biome wrong here? |cff4fc2f7Fix Biomes|r corrects it.",
    targets = function(f) return { f.hereLabel, f.biomeBtn, f.hereText } end },
  { title = "Why isn't it on?",
    text = "This bar shows which rules apply now. Select a rule, and it says why its gear isn't going on.",
    targets = function(f) return { f.statusBar } end },
  { title = "Weapon and trinket buttons",
    text = "|cff4fc2f7Alt-Click|r your main hand: two weapons on one key, in combat too.",
    sub = "|cff4fc2f7Alt-Click|r a trinket slot for a trinket button you can click and bind.",
    before = selectSet,   -- the slots show the weapons and trinkets you wear, not a rule's
    targets = function(f) return slotsOf(f, { 13, 14, 16 }) end },
  { title = "Birthday Suit",
    text = "One click takes off everything that can lose durability, so a wipe costs no repairs. Click again to dress up.",
    sub = function()
      if IS.NakedUI and IS.NakedUI.isShown() then return "It's on your screen: drag it anywhere, right-click it for a key." end
      return "Put the button on your screen below, or later in Options. /gsw naked works too."
    end,
    action = function()
      if IS.NakedUI and not IS.NakedUI.isShown() then
        return "Show the Button", function() IS.NakedUI.setShown(true) T.go(T.step) end
      end
    end,
    -- the button itself, outside the window, when it's shown
    screen = function() return IS.NakedUI and IS.NakedUI.isShown() and IS.NakedUI.button or nil end },
  { title = "Options and Pause",
    text = "Settings are under |cff4fc2f7Options|r. Pause stops all swapping until you click it again.",
    targets = function(f) return { f.optionsBtn, f.pauseBtn } end },
  { title = "You're all set",
    text = function()
      local ex = T.madeExample and IS.Rules.get(T.madeExample)
      if ex then return "Put an item in |cffffd133" .. ex.name .. "|r and mount up to see it swap. Delete it any time." end
      return "Make a rule, give it a condition and an item, and GearSwapper+ does the rest."
    end,
    sub = "/gsw tour shows this again.",
    targets = nil },
}

----------------------------------------------------------------------
-- Drawing helpers
----------------------------------------------------------------------
local function setColor(t, c)
  if t.SetColorTexture then t:SetColorTexture(c[1], c[2], c[3], c[4] or 1)
  else t:SetTexture(c[1], c[2], c[3], c[4] or 1) end
end

local function tex(f, c, layer, sub)
  local t = f:CreateTexture(nil, layer or "BACKGROUND", nil, sub)
  setColor(t, c)
  return t
end

local function border(f, c, size, layer)
  local edges = {}
  for _, e in ipairs({ { "TOPLEFT", "TOPRIGHT", nil, size }, { "BOTTOMLEFT", "BOTTOMRIGHT", nil, size },
                       { "TOPLEFT", "BOTTOMLEFT", size, nil }, { "TOPRIGHT", "BOTTOMRIGHT", size, nil } }) do
    local t = tex(f, c, layer or "BORDER")
    t:SetPoint(e[1])
    t:SetPoint(e[2])
    if e[3] then t:SetWidth(e[3]) end
    if e[4] then t:SetHeight(e[4]) end
    edges[#edges + 1] = t
  end
  return edges
end

local function text(parent, size, c, font)
  local fs = parent:CreateFontString(nil, "OVERLAY")
  if not fs:SetFont(font or FONT, size, "") and font then fs:SetFont(FONT, size, "") end
  fs:SetTextColor(c[1], c[2], c[3], c[4] or 1)
  fs:SetJustifyH("LEFT")
  if fs.SetWordWrap then fs:SetWordWrap(true) end
  return fs
end

local function button(parent, w, label, primary, onClick)
  local b = CreateFrame("Button", nil, parent)
  b:SetSize(w, 26)
  b.base = primary and C.primary or C.btn
  b.bg = tex(b, b.base)
  b.bg:SetAllPoints()
  border(b, primary and C.edge or C.btnLine, 1)
  b.text = text(b, 12, primary and { 1, 1, 1, 1 } or C.text)
  b.text:SetPoint("CENTER")
  b.text:SetJustifyH("CENTER")
  b.text:SetText(label)
  b:SetScript("OnEnter", function(self) setColor(self.bg, C.btnHi) end)
  b:SetScript("OnLeave", function(self) setColor(self.bg, self.base) end)
  b:SetScript("OnClick", onClick)
  return b
end

local function val(x) if type(x) == "function" then return x() end return x end
local function num(x) return tonumber(x) or 0 end
local function height(fs, fallback)
  local h = fs.GetStringHeight and fs:GetStringHeight()
  return (type(h) == "number" and h > 0) and h or fallback
end

----------------------------------------------------------------------
-- The card
----------------------------------------------------------------------
local function buildCard()
  local c = CreateFrame("Frame", "GearSwapperPlusTour", UIParent)
  c:SetFrameStrata("DIALOG")
  if c.SetToplevel then c:SetToplevel(true) end
  c:SetClampedToScreen(true)
  c:EnableMouse(true)
  c:SetSize(CARD_W, 200)
  c.bg = tex(c, C.bg, "BACKGROUND", 0)
  c.bg:SetAllPoints()
  border(c, C.edge, 1)
  -- pointer toward the lit part: an edge-coloured square turned 45 degrees, half under the card
  c.arrow = tex(c, C.edge, "BACKGROUND", -8)
  c.arrow:SetSize(14, 14)
  if c.arrow.SetRotation then pcall(c.arrow.SetRotation, c.arrow, math.pi / 4) end

  c.logo = c:CreateTexture(nil, "ARTWORK")
  c.logo:SetTexture("Interface\\AddOns\\GearSwapperPlus\\Art\\logo")
  c.logo:SetSize(48, 48)
  c.logo:SetPoint("TOPLEFT", PAD, -PAD)

  c.kicker = text(c, 10, C.edge)
  c.skip = CreateFrame("Button", nil, c)
  c.skip:SetSize(70, 16)
  c.skip:SetPoint("TOPRIGHT", -PAD + 6, -PAD + 2)
  c.skip.text = text(c.skip, 11, C.muted)
  c.skip.text:SetPoint("RIGHT", -6, 0)
  c.skip.text:SetJustifyH("RIGHT")
  c.skip.text:SetText("Skip Tour")
  c.skip:SetScript("OnEnter", function(self) self.text:SetTextColor(1, 1, 1, 1) end)
  c.skip:SetScript("OnLeave", function(self) self.text:SetTextColor(C.muted[1], C.muted[2], C.muted[3], 1) end)
  c.skip:SetScript("OnClick", function() T.stop() end)

  c.title = text(c, 19, C.gold, "Fonts\\MORPHEUS.TTF")
  if c.title.SetShadowOffset then c.title:SetShadowOffset(1, -1) c.title:SetShadowColor(0, 0, 0, 1) end
  c.body = text(c, 13, C.text)
  c.sub = text(c, 12, C.muted)
  if c.body.SetSpacing then c.body:SetSpacing(2) c.sub:SetSpacing(2) end

  c.dots = {}
  for i = 1, #T.STEPS do
    local d = tex(c, C.off, "ARTWORK")
    d:SetSize(16, 4)
    c.dots[i] = d
  end

  c.next = button(c, 90, "Next", true, function() T.next() end)
  c.back = button(c, 70, "Back", false, function() T.back() end)
  c.next:SetPoint("BOTTOMRIGHT", -PAD, PAD - 4)
  c.back:SetPoint("RIGHT", c.next, "LEFT", -8, 0)
  -- a step's own button (Show the Button), at the left
  c.act = button(c, 120, "", false, function() if c.actFn then c.actFn() end end)
  c.act:SetPoint("BOTTOMLEFT", PAD, PAD - 4)
  c.act:Hide()

  -- Escape skips (the window closes with it too)
  c:SetScript("OnHide", function() if T.step then T.stop() end end)
  if UISpecialFrames then table.insert(UISpecialFrames, "GearSwapperPlusTour") end
  c:Hide()
  return c
end

-- Lay out the card's words; returns its height.
local function layout(c, o)
  local w = o.width
  c:SetWidth(w)
  local left = o.logo and (PAD + 48 + 14) or PAD
  c.logo:SetShown(o.logo and true or false)
  c.kicker:ClearAllPoints()
  c.kicker:SetPoint("TOPLEFT", left, -PAD - (o.logo and 6 or 0))
  c.kicker:SetText(o.kicker)
  c.skip:SetShown(o.skip and true or false)
  c.title:ClearAllPoints()
  c.title:SetPoint("TOPLEFT", c.kicker, "BOTTOMLEFT", 0, -5)
  c.title:SetWidth(w - left - PAD)
  c.title:SetText(o.title)
  local y = PAD + (o.logo and 6 or 0) + 12 + 5 + height(c.title, 22)
  if o.logo then y = math.max(y, PAD + 48) end
  y = y + 10
  c.body:ClearAllPoints()
  c.body:SetPoint("TOPLEFT", PAD, -y)
  c.body:SetWidth(w - PAD * 2)
  c.body:SetText(o.text or "")
  y = y + height(c.body, 34)
  c.sub:ClearAllPoints()
  if o.sub and o.sub ~= "" then
    c.sub:SetPoint("TOPLEFT", PAD, -y - 6)
    c.sub:SetWidth(w - PAD * 2)
    c.sub:SetText(o.sub)
    c.sub:Show()
    y = y + 6 + height(c.sub, 30)
  else
    c.sub:Hide()
  end
  for i, d in ipairs(c.dots) do
    d:ClearAllPoints()
    if o.dot then
      d:SetPoint("TOPLEFT", PAD + (i - 1) * 21, -y - 14)
      setColor(d, i <= o.dot and C.edge or C.off)
      d:Show()
    else
      d:Hide()
    end
  end
  if o.dot then y = y + 18 end
  c.next.text:SetText(o.nextText or "Next")
  c.next:SetWidth(o.nextW or 90)
  c.back.text:SetText(o.backText or "Back")
  c.back:SetWidth(o.backW or 70)
  c.back:SetShown(o.back ~= false)
  c.actFn = o.actionFn
  c.act:SetShown(o.action ~= nil)
  if o.action then c.act.text:SetText(o.action) end
  y = y + 16 + 26 + PAD - 4
  c:SetHeight(y)
  return y
end

----------------------------------------------------------------------
-- The dimmer over the window
----------------------------------------------------------------------
local function buildDim(f)
  local d = CreateFrame("Frame", nil, f)
  d:SetAllPoints(f)
  d:SetFrameLevel(num(f:GetFrameLevel()) + 60)
  d.parts = {}
  for i = 1, 4 do d.parts[i] = tex(d, C.dim, "BACKGROUND") end
  d.hole = CreateFrame("Frame", nil, d)
  d.edges = border(d.hole, C.edge, 2, "ARTWORK")
  -- a pulsing outline outside the lit part: nothing drawn over what it explains
  d.halos = {}
  for i, off in ipairs({ 4, 8 }) do
    local h = CreateFrame("Frame", nil, d.hole)
    h:SetPoint("TOPLEFT", -off, off)
    h:SetPoint("BOTTOMRIGHT", off, -off)
    border(h, C.edge, 2, "ARTWORK")
    h.base = i == 1 and 0.55 or 0.25
    d.halos[i] = h
  end
  d.t = 0
  d:SetScript("OnUpdate", function(self, elapsed)
    self.t = self.t + (elapsed or 0)
    local p = 0.5 + 0.5 * math.sin(self.t * 4)
    for _, h in ipairs(self.halos) do h:SetAlpha(h.base * p) end
    self.wait = (self.wait or 0) - (elapsed or 0)
    if self.wait <= 0 then self.wait = 0.1 T.place() end
  end)
  d:Hide()
  return d
end

-- The lit rectangle: every target's box, in the window's units from its bottom left.
function T.rect(f, list)
  local fl, fb = num(f:GetLeft()), num(f:GetBottom())
  local l, b, r, t
  for _, o in ipairs(list or {}) do
    local ol, ob, ow, oh = o.GetLeft and o:GetLeft(), o.GetBottom and o:GetBottom(), o.GetWidth and o:GetWidth(), o.GetHeight and o:GetHeight()
    if tonumber(ol) and tonumber(ob) and (not o.IsShown or o:IsShown()) then
      local ox, oy = ol - fl, ob - fb
      l, b = math.min(l or ox, ox), math.min(b or oy, oy)
      r, t = math.max(r or ox + num(ow), ox + num(ow)), math.max(t or oy + num(oh), oy + num(oh))
    end
  end
  if not l then return nil end
  local W, H = num(f:GetWidth()), num(f:GetHeight())
  local p = 5
  return math.max(0, l - p), math.max(0, b - p), math.min(W, r + p), math.min(H, t + p)
end

local function cut(d, f, l, b, r, t)
  local W = num(f:GetWidth())
  local P = d.parts
  for _, x in ipairs(P) do x:ClearAllPoints() end
  if not l then
    P[1]:SetAllPoints(d) P[1]:Show()
    for i = 2, 4 do P[i]:Hide() end
    d.hole:Hide()
    return
  end
  for i = 1, 4 do P[i]:Show() end
  P[1]:SetPoint("TOPLEFT", d, "TOPLEFT")                    -- above
  P[1]:SetPoint("BOTTOMRIGHT", d, "BOTTOMLEFT", W, t)
  P[2]:SetPoint("TOPLEFT", d, "BOTTOMLEFT", 0, b)          -- below
  P[2]:SetPoint("BOTTOMRIGHT", d, "BOTTOMRIGHT")
  P[3]:SetPoint("TOPLEFT", d, "BOTTOMLEFT", 0, t)          -- left
  P[3]:SetPoint("BOTTOMRIGHT", d, "BOTTOMLEFT", l, b)
  P[4]:SetPoint("TOPLEFT", d, "BOTTOMLEFT", r, t)          -- right
  P[4]:SetPoint("BOTTOMRIGHT", d, "BOTTOMLEFT", W, b)
  d.hole:ClearAllPoints()
  d.hole:SetPoint("BOTTOMLEFT", d, "BOTTOMLEFT", l, b)
  d.hole:SetSize(math.max(1, r - l), math.max(1, t - b))
  d.hole:Show()
end

-- An outline for a button on the screen (outside the window), pulsing like the hole's.
function T.buildSpot()
  local sp = CreateFrame("Frame", nil, UIParent)
  sp:SetFrameStrata("HIGH")
  border(sp, C.edge, 2, "ARTWORK")
  sp.halos = {}
  for i, off in ipairs({ 4, 8 }) do
    local h = CreateFrame("Frame", nil, sp)
    h:SetPoint("TOPLEFT", -off, off)
    h:SetPoint("BOTTOMRIGHT", off, -off)
    border(h, C.edge, 2, "ARTWORK")
    h.base = i == 1 and 0.55 or 0.25
    sp.halos[i] = h
  end
  sp.t = 0
  sp:SetScript("OnUpdate", function(self, elapsed)
    self.t = self.t + (elapsed or 0)
    local p = 0.5 + 0.5 * math.sin(self.t * 4)
    for _, h in ipairs(self.halos) do h:SetAlpha(h.base * p) end
  end)
  sp:Hide()
  return sp
end

-- Put the dimmer's hole and the card where the current step wants them.
function T.place()
  local c, s = T.card, T.step and T.STEPS[T.step]
  if not c or not c:IsShown() then return end
  local f = UIf()
  local list = s and s.targets and f and s.targets(f)
  local out = s and s.screen and s.screen()   -- a button on the screen, outside the window
  local l, b, r, t
  if f and T.dim then
    if list then l, b, r, t = T.rect(f, list) end
    cut(T.dim, f, l, b, r, t)
  end
  c:ClearAllPoints()
  c.arrow:Hide()
  if T.spot then T.spot:Hide() end
  local fs, us = f and num(f:GetEffectiveScale()) or 0, num(UIParent:GetEffectiveScale())
  local hl, hr, hb, ht
  if out and tonumber((out:GetLeft())) and us > 0 then
    -- outline the button itself, in UIParent units
    local os = num(out:GetEffectiveScale())
    hl, hb = num(out:GetLeft()) * os, num(out:GetBottom()) * os
    hr, ht = hl + num(out:GetWidth()) * os, hb + num(out:GetHeight()) * os
    T.spot = T.spot or T.buildSpot()
    T.spot:ClearAllPoints()
    T.spot:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", hl / us - 5, hb / us - 5)
    T.spot:SetSize((hr - hl) / us + 10, (ht - hb) / us + 10)
    T.spot:Show()
    c:SetScale(1)
  elseif l and fs > 0 and us > 0 then
    c:SetScale(math.max(0.7, fs / us))
    local fx, fy = num(f:GetLeft()) * fs, num(f:GetBottom()) * fs
    hl, hr, hb, ht = fx + l * fs, fx + r * fs, fy + b * fs, fy + t * fs
  else
    c:SetScale(1)
    c:SetPoint("CENTER", UIParent, "CENTER", 0, 40)
    return
  end
  -- screen pixels: the lit part, the card and the screen
  local cs = num(c:GetEffectiveScale())
  if cs <= 0 then cs = us end
  local sw = num(UIParent:GetWidth()) * us
  local cw, ch = num(c:GetWidth()) * cs, num(c:GetHeight()) * cs
  local midY = (hb + ht) / 2
  local gap = 16 * cs
  local x, side
  if hr + gap + cw <= sw then x, side = hr + gap, "LEFT"
  elseif hl - gap - cw >= 0 then x, side = hl - gap - cw, "RIGHT" end
  if side then
    local y = math.max(ch / 2, midY)
    c:SetPoint("LEFT", UIParent, "BOTTOMLEFT", x / cs, y / cs)
    -- arrow at the card's edge, level with the hole's middle (kept on the card)
    local dy = math.max(-ch / 2 + 16 * cs, math.min(ch / 2 - 16 * cs, midY - y)) / cs
    c.arrow:ClearAllPoints()
    c.arrow:SetPoint("CENTER", c, side, 0, dy)
    c.arrow:Show()
  else
    -- no room beside it: in the middle of the screen
    c:SetPoint("CENTER", UIParent, "CENTER", 0, 0)
  end
end

----------------------------------------------------------------------
-- Flow
----------------------------------------------------------------------
local function card()
  T.card = T.card or buildCard()
  return T.card
end

local function showDim(on)
  local f = UIf()
  if not f then return end
  T.dim = T.dim or buildDim(f)
  T.dim:SetShown(on)
end

function T.go(i)
  local s = T.STEPS[i]
  if not s then T.stop(true) return end
  IS.UI:Open()
  local f = UIf()
  if not f.tourHooked then
    f.tourHooked = true
    f:HookScript("OnHide", function() if T.step then T.stop() end end)
  end
  T.step = i
  if s.before then s.before() end
  local c = card()
  local last = i == #T.STEPS
  local actText, actFn
  if s.action then actText, actFn = s.action() end
  layout(c, {
    width = CARD_W, kicker = "STEP " .. i .. " OF " .. #T.STEPS, skip = not last,
    title = s.title, text = val(s.text), sub = val(s.sub), dot = i,
    back = i > 1, nextText = last and "Finish" or "Next",
    action = actText, actionFn = actFn,
  })
  showDim(true)
  c:Show()
  if c.Raise then c:Raise() end
  T.place()
end

function T.next()
  if T.step == nil then T.go(1) return end
  T.go(T.step + 1)
end

function T.back()
  if T.step and T.step > 1 then T.go(T.step - 1) end
end

function T.start()
  if IS.db then IS.db.tourSeen = true end
  T.go(1)
end

-- finished: true from the last step's Finish
function T.stop(finished)
  T.step = nil
  if IS.db then IS.db.tourSeen = true end
  if T.dim then T.dim:Hide() end
  if T.spot then T.spot:Hide() end
  if T.card and T.card:IsShown() then T.card:Hide() end
end

function T.welcome()
  local c = card()
  T.step = nil
  if IS.db then IS.db.tourSeen = true end
  -- a first install: no What's New over the top of this
  if IS.char then IS.char.newsSeen = IS.version end
  if IS.News and IS.News.frame and IS.News.frame:IsShown() then IS.News.frame:Hide() end
  layout(c, {
    width = WELCOME_W, logo = true, kicker = "WELCOME", title = "GearSwapper+",
    text = "It puts the right gear on for you: when you mount up, enter a dungeon, stand in a biome or switch spec.",
    sub = "A short tour shows you how. About a minute. You can skip it, and /gsw tour brings it back any time.",
    nextText = "Start the Tour", nextW = 120, backText = "Not Now", backW = 80,
  })
  c.next:SetScript("OnClick", function()
    c.next:SetScript("OnClick", function() T.next() end)
    c.back:SetScript("OnClick", function() T.back() end)
    T.go(1)
  end)
  c.back:SetScript("OnClick", function()
    c.next:SetScript("OnClick", function() T.next() end)
    c.back:SetScript("OnClick", function() T.back() end)
    c:Hide()
    IS:Print("type /gsw tour any time for the tour.")
  end)
  c.arrow:Hide()
  c:SetScale(1)
  c:ClearAllPoints()
  c:SetPoint("CENTER", UIParent, "CENTER", 0, 60)
  c:Show()
  if c.Raise then c:Raise() end
end

-- Someone who already used GearSwapper+ (rules, or an older version seen) needs no welcome.
function T.isNew()
  local char, db = IS.char, IS.db
  if not char or not db or db.tourSeen then return false end
  if #(char.rules or {}) > 0 then return false end
  if char.newsSeen and IS.News and IS.News.compare(char.newsSeen, IS.version) < 0 then return false end
  return true
end

function T.check()
  if T.isNew() then T.welcome()
  elseif IS.db and not IS.db.tourSeen then IS.db.tourSeen = true end
end

local ev = CreateFrame("Frame")
ev:RegisterEvent("PLAYER_ENTERING_WORLD")
ev:SetScript("OnEvent", function(self, event)
  if event == "PLAYER_ENTERING_WORLD" then
    self:UnregisterEvent("PLAYER_ENTERING_WORLD")
    C_Timer.After(3.2, function()
      if InCombatLockdown and InCombatLockdown() then
        self:RegisterEvent("PLAYER_REGEN_ENABLED")
      else
        pcall(T.check)
      end
    end)
  elseif event == "PLAYER_REGEN_ENABLED" then
    self:UnregisterEvent("PLAYER_REGEN_ENABLED")
    pcall(T.check)
  end
end)
