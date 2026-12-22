-- UI/News.lua: the What's New window. Opens once after login when the addon is
-- newer than the version this character last saw, listing every version since
-- (IS.NEWS, generated from CHANGELOG.md). Never on a first install.
-- /gsw news reopens it.
local _, IS = ...
IS = IS or {}

local N = {}
IS.News = N

local FONT = STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF"
local W, BODY_H, PAD = 580, 330, 20
local TEXT_W = W - PAD * 2 - 24 -- room for the scroll bar

local C = {
  bg     = { 0.06, 0.07, 0.09, 0.98 },
  head1  = { 0.10, 0.17, 0.22, 1 },
  head2  = { 0.07, 0.09, 0.13, 1 },
  foot   = { 0.07, 0.08, 0.11, 1 },
  line   = { 0.14, 0.16, 0.20, 1 },
  edge   = { 0.31, 0.76, 0.97, 1 },
  btn    = { 0.10, 0.11, 0.14, 1 },
  btnHi  = { 0.16, 0.19, 0.24, 1 },
  btnLine = { 0.18, 0.21, 0.25, 1 },
  primary = { 0.09, 0.19, 0.25, 1 },
  muted  = { 0.60, 0.62, 0.65, 1 },
  text   = { 0.90, 0.91, 0.92, 1 },
  gold   = { 1.00, 0.82, 0.20, 1 },
}

----------------------------------------------------------------------
-- Versions
----------------------------------------------------------------------
-- -1, 0, 1 for "0.8.5" vs "0.9.0" (missing parts count as 0)
function N.compare(a, b)
  local pa, pb = {}, {}
  for n in tostring(a):gmatch("%d+") do pa[#pa + 1] = tonumber(n) end
  for n in tostring(b):gmatch("%d+") do pb[#pb + 1] = tonumber(n) end
  for i = 1, math.max(#pa, #pb) do
    local x, y = pa[i] or 0, pb[i] or 0
    if x ~= y then return x < y and -1 or 1 end
  end
  return 0
end

-- Versions newer than `since` (all of them if since is nil), newest first.
function N.since(since)
  local out = {}
  for _, e in ipairs(IS.NEWS or {}) do
    if not since or N.compare(e.version, since) > 0 then out[#out + 1] = e end
  end
  return out
end

-- Called at login: open if this character has seen an older version.
function N.check()
  local char, db = IS.char, IS.db
  if not char or not db then return end
  local seen, now = char.newsSeen, IS.version
  if not seen then
    -- first install: nothing to announce. Upgrading from a version before this
    -- window existed (the character has gear sets or rules): show this version's notes.
    local prev = IS.NEWS and IS.NEWS[2]
    local old = (next(char.sets or {}) ~= nil or #(char.rules or {}) > 0) and prev and prev.version
    if not old then char.newsSeen = now return end
    seen = old
  end
  if N.compare(now, seen) <= 0 then return end
  if db.newsPopup == false then char.newsSeen = now return end
  if #N.since(seen) == 0 then char.newsSeen = now return end
  N.open(seen)
end

----------------------------------------------------------------------
-- Window
----------------------------------------------------------------------
local function setColor(t, c)
  if t.SetColorTexture then t:SetColorTexture(c[1], c[2], c[3], c[4] or 1)
  else t:SetTexture(c[1], c[2], c[3], c[4] or 1) end
end

local function fill(f, c, layer)
  local t = f:CreateTexture(nil, layer or "BACKGROUND")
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

local function text(parent, size, c, font, flags)
  local fs = parent:CreateFontString(nil, "OVERLAY")
  if not fs:SetFont(font or FONT, size, flags or "") and font then fs:SetFont(FONT, size, flags or "") end
  fs:SetTextColor(c[1], c[2], c[3], c[4] or 1)
  fs:SetJustifyH("LEFT")
  return fs
end

local function hline(parent, c)
  local t = parent:CreateTexture(nil, "ARTWORK")
  setColor(t, c)
  t:SetHeight(1)
  return t
end

local function button(parent, w, label, primary, onClick)
  local b = CreateFrame("Button", nil, parent)
  b:SetSize(w, 28)
  b.base = primary and C.primary or C.btn
  b.bg = fill(b, b.base)
  b.edges = border(b, primary and C.edge or C.btnLine)
  b.text = text(b, 12, primary and { 1, 1, 1, 1 } or C.text)
  b.text:SetPoint("CENTER")
  b.text:SetJustifyH("CENTER")
  b.text:SetText(label)
  b:SetScript("OnEnter", function(self) setColor(self.bg, C.btnHi) end)
  b:SetScript("OnLeave", function(self) setColor(self.bg, self.base) end)
  b:SetScript("OnClick", onClick)
  return b
end

local function pill(parent, label, on)
  local p = CreateFrame("Frame", nil, parent)
  p.bg = fill(p, on and C.primary or C.bg)
  border(p, on and C.edge or C.btnLine)
  p.text = text(p, 11, on and { 1, 1, 1, 1 } or C.muted)
  p.text:SetPoint("CENTER")
  p.text:SetText(label)
  p:SetSize((p.text:GetStringWidth() or 40) + 14, 18)
  return p
end

local function build()
  local f = CreateFrame("Frame", "GearSwapperPlusNews", UIParent)
  f:SetSize(W, 100 + BODY_H + 52)
  f:SetPoint("CENTER", 0, 40)
  f:SetFrameStrata("DIALOG")
  f:SetToplevel(true)
  f:EnableMouse(true)
  f:SetMovable(true)
  f:SetClampedToScreen(true)
  f:RegisterForDrag("LeftButton")
  f:SetScript("OnDragStart", f.StartMoving)
  f:SetScript("OnDragStop", f.StopMovingOrSizing)
  fill(f, C.bg)
  border(f, C.edge)

  -- header: logo, label, title, version change
  local head = CreateFrame("Frame", nil, f)
  head:SetPoint("TOPLEFT", 1, -1)
  head:SetPoint("TOPRIGHT", -1, -1)
  head:SetHeight(100)
  local grad = head:CreateTexture(nil, "BACKGROUND")
  grad:SetAllPoints()
  setColor(grad, { 1, 1, 1, 1 })
  if grad.SetGradient and CreateColor then
    pcall(grad.SetGradient, grad, "VERTICAL", CreateColor(unpack(C.head2)), CreateColor(unpack(C.head1)))
  else
    setColor(grad, C.head1)
  end
  local hl = hline(head, { 0.15, 0.22, 0.28, 1 })
  hl:SetPoint("BOTTOMLEFT")
  hl:SetPoint("BOTTOMRIGHT")

  local logo = head:CreateTexture(nil, "ARTWORK")
  logo:SetTexture("Interface\\AddOns\\GearSwapperPlus\\Art\\logo")
  logo:SetSize(64, 64)
  logo:SetPoint("LEFT", PAD, 0)

  local kicker = text(head, 10, C.edge)
  kicker:SetPoint("TOPLEFT", logo, "TOPRIGHT", 16, -2)
  kicker:SetText("WHAT'S NEW")
  local title = text(head, 22, C.gold, "Fonts\\MORPHEUS.TTF", "")
  title:SetShadowOffset(1, -1)
  title:SetShadowColor(0, 0, 0, 1)
  title:SetPoint("TOPLEFT", kicker, "BOTTOMLEFT", 0, -4)
  title:SetText("GearSwapper+ Updated")
  f.verRow = CreateFrame("Frame", nil, head)
  f.verRow:SetSize(400, 20)
  f.verRow:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -6)

  local close = button(head, 26, "x", false, function() f:Hide() end)
  close:SetHeight(24)
  close:SetPoint("TOPRIGHT", -8, -8)

  -- body: scrolling version notes
  local sf = CreateFrame("ScrollFrame", "GearSwapperPlusNewsScroll", f, "UIPanelScrollFrameTemplate")
  sf:SetPoint("TOPLEFT", PAD, -100 - 14)
  sf:SetPoint("BOTTOMRIGHT", -PAD - 22, 52 + 8)
  local content = CreateFrame("Frame", nil, sf)
  content:SetSize(TEXT_W, 10)
  sf:SetScrollChild(content)
  f.scroll, f.content = sf, content
  f.pool = { fs = {}, tex = {} }

  -- footer
  local foot = CreateFrame("Frame", nil, f)
  foot:SetPoint("BOTTOMLEFT", 1, 1)
  foot:SetPoint("BOTTOMRIGHT", -1, 1)
  foot:SetHeight(52)
  fill(foot, C.foot)
  local fl = hline(foot, C.line)
  fl:SetPoint("TOPLEFT")
  fl:SetPoint("TOPRIGHT")

  local cb = CreateFrame("CheckButton", nil, foot, "UICheckButtonTemplate")
  cb:SetSize(24, 24)
  cb:SetPoint("LEFT", PAD - 4, 0)
  local cbText = text(foot, 12, C.muted)
  cbText:SetPoint("LEFT", cb, "RIGHT", 4, 0)
  cbText:SetText("Show after updates")
  cb:SetScript("OnClick", function(self) IS.db.newsPopup = self:GetChecked() and true or false end)
  f.showBox = cb

  local got = button(foot, 84, "Got It", true, function() f:Hide() end)
  got:SetPoint("RIGHT", -PAD, 0)
  f.allBtn = button(foot, 118, "Full Changelog", false, function()
    if f.showingAll then N.open(f.since) else N.open(f.since, true) end
  end)
  f.allBtn:SetPoint("RIGHT", got, "LEFT", -10, 0)

  f:SetScript("OnHide", function()
    if IS.char then IS.char.newsSeen = IS.version end
  end)
  if UISpecialFrames then table.insert(UISpecialFrames, "GearSwapperPlusNews") end
  f:Hide()
  return f
end

-- reusable font strings / lines for the notes
local function getFS(f, i, size, c)
  local fs = f.pool.fs[i]
  if not fs then
    fs = text(f.content, size, c)
    f.pool.fs[i] = fs
  end
  fs:SetFont(FONT, size, "")
  fs:SetTextColor(c[1], c[2], c[3], c[4] or 1)
  fs:SetJustifyH("LEFT")
  fs:SetJustifyV("TOP")
  fs:ClearAllPoints()
  fs:Show()
  return fs
end

local function getTex(f, i)
  local t = f.pool.tex[i]
  if not t then
    t = f.content:CreateTexture(nil, "ARTWORK")
    f.pool.tex[i] = t
  end
  t:ClearAllPoints()
  t:Show()
  return t
end

local function height(fs, fallback)
  local h = fs.GetStringHeight and fs:GetStringHeight()
  return (type(h) == "number" and h > 0) and h or fallback
end

local function drawVersions(f, list)
  for _, fs in ipairs(f.pool.fs) do fs:Hide() end
  for _, t in ipairs(f.pool.tex) do t:Hide() end
  local nfs, ntex, y = 0, 0, 0
  for vi, e in ipairs(list) do
    if vi > 1 then
      ntex = ntex + 1
      local sep = getTex(f, ntex)
      setColor(sep, C.line)
      sep:SetHeight(1)
      sep:SetPoint("TOPLEFT", 0, -y - 6)
      sep:SetPoint("TOPRIGHT", 0, -y - 6)
      y = y + 20
    end
    nfs = nfs + 1
    local h = getFS(f, nfs, 15, { 1, 1, 1, 1 })
    h:SetWidth(0)
    h:SetText("Version " .. e.version)
    h:SetPoint("TOPLEFT", 0, -y)
    if e.date ~= "" then
      nfs = nfs + 1
      local d = getFS(f, nfs, 11, C.muted)
      d:SetWidth(0)
      d:SetText(e.date)
      d:SetPoint("BOTTOMLEFT", h, "BOTTOMRIGHT", 10, 1)
    end
    if vi == 1 and N.compare(e.version, IS.version) == 0 then
      ntex = ntex + 1
      local badge = getTex(f, ntex)
      setColor(badge, C.edge)
      badge:SetSize(52, 16)
      badge:SetPoint("TOPRIGHT", 0, -y)
      nfs = nfs + 1
      local bt = getFS(f, nfs, 9, C.bg)
      bt:SetWidth(0)
      bt:SetText("LATEST")
      bt:SetPoint("CENTER", badge, "CENTER", 0, 0)
    end
    y = y + 26
    for _, item in ipairs(e.items) do
      ntex = ntex + 1
      local dot = getTex(f, ntex)
      setColor(dot, C.edge)
      dot:SetSize(5, 5)
      if dot.SetRotation then pcall(dot.SetRotation, dot, math.pi / 4) end
      dot:SetPoint("TOPLEFT", 2, -y - 6)
      nfs = nfs + 1
      local fs = getFS(f, nfs, 13, C.text)
      fs:SetWidth(TEXT_W - 16)
      if fs.SetWordWrap then fs:SetWordWrap(true) end
      if fs.SetSpacing then fs:SetSpacing(3) end
      fs:SetText(item)
      fs:SetPoint("TOPLEFT", 16, -y)
      y = y + height(fs, 16) + 8
    end
  end
  f.content:SetHeight(math.max(10, y))
  f.scroll:SetVerticalScroll(0)
end

local function drawVersionRow(f, since, count)
  local row = f.verRow
  for _, k in ipairs(N.rowKids or {}) do k:Hide() end
  N.rowKids = {}
  local x = 0
  local function add(w, gap) N.rowKids[#N.rowKids + 1] = w w:SetPoint("LEFT", x, 0) x = x + (w:GetWidth() or 40) + (gap or 8) end
  if since then
    add(pill(row, "v" .. since, false))
    local arrow = text(row, 13, C.edge)
    arrow:SetText("->")
    arrow:SetWidth(18)
    add(arrow)
  end
  add(pill(row, "v" .. IS.version, true), 10)
  local note = text(row, 12, C.muted)
  note:SetText(count == 1 and "1 update since you last played"
    or (count .. " updates since you last played"))
  note:SetWidth(260)
  if since then add(note) end
end

-- since: the version last seen (nil = none); all: show every version
function N.open(since, all)
  local f = N.frame or build()
  N.frame = f
  f.since, f.showingAll = since, all and true or false
  local list = (all or not since) and N.since(nil) or N.since(since)
  if #list == 0 then list = N.since(nil) end
  drawVersionRow(f, since, #N.since(since))
  drawVersions(f, list)
  f.allBtn.text:SetText(f.showingAll and since and "Only New" or "Full Changelog")
  if since then f.allBtn:Show() else f.allBtn:Hide() end
  f.showBox:SetChecked(IS.db.newsPopup ~= false)
  f:Show()
  if f.Raise then f:Raise() end
end

-- Show once the player is in the world and out of combat.
local ev = CreateFrame("Frame")
ev:RegisterEvent("PLAYER_ENTERING_WORLD")
ev:SetScript("OnEvent", function(self, event, isLogin, isReload)
  if event == "PLAYER_ENTERING_WORLD" then
    self:UnregisterEvent("PLAYER_ENTERING_WORLD")
    C_Timer.After(3, function()
      if InCombatLockdown and InCombatLockdown() then
        self:RegisterEvent("PLAYER_REGEN_ENABLED")
      else
        pcall(N.check)
      end
    end)
  elseif event == "PLAYER_REGEN_ENABLED" then
    self:UnregisterEvent("PLAYER_REGEN_ENABLED")
    pcall(N.check)
  end
end)
