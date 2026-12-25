-- UI/BiomeStrip.lua: a small strip on screen with the biomes you're standing in.
-- From Biomes Forever by tovox (MIT, see THIRD-PARTY-NOTICES.md). It shows the
-- same biomes the rules use, your own fixes included. Drag to move, hover for
-- the full names, right-click for options.
local _, IS = ...
IS = IS or {}

local D = {}
IS.BiomeStrip = D

-- Alphabetical by short name, the order the strip uses.
D.SHORT = {
  { id = "cave",     short = "Cavern",    color = "b8a08a" },
  { id = "city",     short = "City",      color = "ffc94d" },
  { id = "desert",   short = "Desert",    color = "f0dca0" },
  { id = "forest",   short = "Forest",    color = "6fd36a" },
  { id = "haunted",  short = "Haunted",   color = "b98cff" },
  { id = "mountain", short = "Mountain",  color = "a9b6c6" },
  { id = "snowy",    short = "Snowy",     color = "c2ebff" },
  { id = "marsh",    short = "Swamp",     color = "4fbf9f" },
  { id = "volcanic", short = "Volcanic",  color = "ff6a2a" },
  { id = "waste",    short = "Wasteland", color = "d68b4f" },
}

local GREY = "9d9d9d"
local SEPARATOR = "|cff7f7f7f \194\183 |r"

local function rgb(hex)
  return tonumber(hex:sub(1, 2), 16) / 255, tonumber(hex:sub(3, 4), 16) / 255, tonumber(hex:sub(5, 6), 16) / 255
end

local function opts()
  IS.db.ui = IS.db.ui or {}
  IS.db.ui.strip = IS.db.ui.strip or {}
  return IS.db.ui.strip
end

-- The standalone addon shows the same strip: leave it to that one if it's on.
function D.standalone()
  local fn = (C_AddOns and C_AddOns.IsAddOnLoaded) or IsAddOnLoaded
  return fn ~= nil and fn("BiomesForever") and true or false
end

function D.isShown() return IS.db ~= nil and not opts().hidden end

local function unknown(ctx) return tostring(ctx.biomeSource):find("^unknown") ~= nil end

function D.text(ctx)
  local out = {}
  for _, b in ipairs(D.SHORT) do
    if ctx.biomes and ctx.biomes[b.id] then out[#out + 1] = "|cff" .. b.color .. b.short .. "|r" end
  end
  if #out > 0 then return table.concat(out, SEPARATOR) end
  return "|cff" .. GREY .. (unknown(ctx) and "Biome unknown" or "No biome") .. "|r"
end

function D.tooltip(owner)
  local ctx = IS.Conditions.context()
  GameTooltip:SetOwner(owner, "ANCHOR_BOTTOM")
  GameTooltip:AddLine("Biomes Here")
  GameTooltip:AddLine(IS.Biomes.areaName(ctx), 1, 1, 1)
  local any = false
  for _, b in ipairs(D.SHORT) do
    if ctx.biomes[b.id] then
      GameTooltip:AddLine(IS.Biomes.name(b.id), rgb(b.color))
      any = true
    end
  end
  if not any then GameTooltip:AddLine(unknown(ctx) and "Not known here" or "No biome here", rgb(GREY)) end
  GameTooltip:AddLine(" ")
  GameTooltip:AddLine((opts().locked and "Locked." or "Drag: Move.") .. " Right-Click: Options.", 0.6, 0.62, 0.66)
  GameTooltip:Show()
end

----------------------------------------------------------------------
-- Look: which side stays put when the text gets longer, background, font.
-- opts().align "LEFT" / "RIGHT" (nil = center), .alpha 0-1 (nil = 1),
-- .font (path) and .fontName, .size (nil = 12)
----------------------------------------------------------------------
local ALIGN = { { "LEFT", "Left" }, { "CENTER", "Center" }, { "RIGHT", "Right" } }
local SIZES = { 9, 10, 11, 12, 13, 14, 16, 18, 20, 24 }
local function align() return opts().align or "CENTER" end
local function alpha() return tonumber(opts().alpha) or 1 end
local function size() return tonumber(opts().size) or 12 end

-- Hold a strip that was moved by the chosen side, measured from the nearest part of
-- the screen, so it grows the right way and stays put at other resolutions.
local function anchor(f)
  local o = opts()
  local l, rt, t = f:GetLeft(), f:GetRight(), f:GetTop()
  local W, H = UIParent:GetWidth(), UIParent:GetHeight()
  if not (l and rt and t and W and H) then return false end
  local x = align() == "LEFT" and l or align() == "RIGHT" and rt or (l + rt) / 2
  local mid = (l + rt) / 2
  local h, hx = "", W / 2
  if mid < W / 3 then h, hx = "LEFT", 0 elseif mid > W * 2 / 3 then h, hx = "RIGHT", W end
  local v, vy = "TOP", H
  if t < H / 2 then v, vy = "BOTTOM", 0 end
  o.point = { "TOP" .. (align() == "CENTER" and "" or align()), v .. h, x - hx, t - vy, side = align() }
  return true
end

local function place(f)
  local p = opts().point
  f:ClearAllPoints()
  if type(p) == "table" and p[1] then
    f:SetPoint(p[1], UIParent, p[2] or p[1], p[3] or 0, p[4] or 0)
  elseif Minimap then
    f:SetPoint("TOP", Minimap, "BOTTOM", 0, -14)
  else
    f:SetPoint("TOP", UIParent, "TOP", 0, -220)
  end
end

-- Fonts: the game's own, plus the ones other addons share (LibSharedMedia).
function D.fonts()
  local out = {
    { name = "Default" },
    { name = "Friz Quadrata", path = "Fonts\\FRIZQT__.TTF" },
    { name = "Arial Narrow", path = "Fonts\\ARIALN.TTF" },
    { name = "Morpheus", path = "Fonts\\MORPHEUS.TTF" },
    { name = "Skurri", path = "Fonts\\SKURRI.TTF" },
  }
  local seen = {}
  for _, e in ipairs(out) do seen[(e.path or ""):lower()] = true seen[e.name:lower()] = true end
  local ok, LSM = pcall(function() return LibStub and LibStub("LibSharedMedia-3.0", true) end)
  if ok and LSM and LSM.List and LSM.Fetch then
    for _, name in ipairs(LSM:List("font") or {}) do
      local path = LSM:Fetch("font", name, true)
      if type(path) == "string" and not seen[path:lower()] and not seen[name:lower()] then
        seen[path:lower()] = true
        out[#out + 1] = { name = name, path = path }
      end
    end
  end
  return out
end

function D.style()
  local f = D.frame
  if not f then return end
  local default = STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF"
  -- a shared font goes when its addon does: back to the game's
  if not f.label:SetFont(opts().font or default, size(), "") then f.label:SetFont(default, size(), "") end
  f:SetHeight(size() + 10)
  f.bg:SetAlpha(alpha())
  for _, e in ipairs(f.edges) do e:SetAlpha(alpha()) end
  f.now = nil
  D.refresh()
end

function D.setAlign(side)
  opts().align = side ~= "CENTER" and side or nil
  local f = D.frame
  if f and opts().point and anchor(f) then place(f) end
end

function D.refresh(ctx)
  local f = D.frame
  if not (f and D.isShown()) then return end
  local t = D.text(ctx or IS.Conditions.context())
  if t == f.now then return end
  f.now = t
  -- a spot saved before 0.15.4 is held by whichever corner the game picked
  local p = opts().point
  if type(p) == "table" and p.side ~= align() and anchor(f) then place(f) end
  f.label:SetText(t)
  f:SetWidth(math.max(60, math.floor((f.label:GetStringWidth() or 100) + 20)))
  if GameTooltip:IsOwned(f) then D.tooltip(f) end
end

function D.setShown(on)
  opts().hidden = not on or nil
  if on and not D.frame then D.create() end
  D.frame:SetShown(on and true or false)
  D.refresh()
end

local function setLocked(on)
  opts().locked = on and true or nil
  IS:Print(on and "biome strip locked." or "biome strip unlocked. Drag it to move it.")
end

local function reset()
  opts().point = nil
  D.setShown(true)
  place(D.frame)
end

local function named(list, value)
  for _, e in ipairs(list) do if e[1] == value then return e[2] end end
end

-- Second menus. They come back after each pick, so you can try a few in a row.
local PICK = {}
function PICK.align(o, add)
  o[1].text = "Align"
  for _, a in ipairs(ALIGN) do add(a[2], a[1] == align(), function() D.setAlign(a[1]) end) end
end
function PICK.alpha(o, add)
  o[1].text = "Background Opacity"
  for pct = 100, 0, -10 do
    add(pct == 0 and "0% (text only)" or pct .. "%", math.floor(alpha() * 100 + 0.5) == pct,
      function() opts().alpha = pct < 100 and pct / 100 or nil D.style() end)
  end
end
function PICK.font(o, add)
  o[1].text = "Font"
  for _, e in ipairs(D.fonts()) do
    add(e.name, (opts().fontName or "Default") == e.name, function()
      opts().font, opts().fontName = e.path, e.path and e.name or nil
      D.style()
    end)
  end
end
function PICK.size(o, add)
  o[1].text = "Font Size"
  for _, n in ipairs(SIZES) do
    add(n == 12 and "12 (default)" or tostring(n), n == size(), function() opts().size = n ~= 12 and n or nil D.style() end)
  end
end

function D.pickMenu(which, offset)
  local o, acts = { { title = true } }, {}
  PICK[which](o, function(text, on, fn)
    acts[#acts + 1] = fn
    o[#o + 1] = { value = #acts, text = text, checked = on, box = true }
  end)
  o[#o + 1] = { value = "back", text = "Back" }
  IS.UI.openMenu(D.frame, o, function(v, _, at)
    if v == "back" then D.menu() return end
    acts[v]()
    D.pickMenu(which, at)
  end, offset)
end

function D.menu()
  local f = D.frame
  GameTooltip:Hide()
  IS.UI.openMenu(f, {
    { title = true, text = "Biome Strip" },
    { value = "fix", text = "Fix Biomes..." },
    { value = "lock", text = "Lock Position", checked = opts().locked, box = true },
    { value = "align", text = "Align: " .. (opts().point and named(ALIGN, align()) or "Center (move the strip to change)"), disabled = not opts().point },
    { value = "alpha", text = "Background Opacity: " .. math.floor(alpha() * 100 + 0.5) .. "%" },
    { value = "font", text = "Font: " .. (opts().fontName or "Default") },
    { value = "size", text = "Font Size: " .. size() },
    { value = "reset", text = "Put Back Under the Minimap" },
    { value = "hide", text = "Hide the Strip" },
  }, function(v)
    if PICK[v] then D.pickMenu(v)
    elseif v == "fix" then IS.UI.biomeMenu(f)
    elseif v == "lock" then setLocked(not opts().locked)
    elseif v == "reset" then reset()
    elseif v == "hide" then
      D.setShown(false)
      IS:Print("biome strip hidden. /biome or Options brings it back.")
    end
  end)
end

-- "/gsw biome <word>" and "/biome <word>"
D.COMMANDS = {
  strip = function() D.setShown(not D.isShown()) end,
  show = function() D.setShown(true) end,
  hide = function() D.setShown(false) end,
  lock = function() setLocked(not opts().locked) end,
  unlock = function() setLocked(false) end,
  place = reset,
}

function D.create()
  if D.frame then return end
  local f = CreateFrame("Frame", "GearSwapperPlusBiomeStrip", UIParent)
  D.frame = f
  f:SetSize(120, 22)
  f:SetFrameStrata("MEDIUM")
  f:SetClampedToScreen(true)
  f:SetMovable(true)
  f:EnableMouse(true)
  f:RegisterForDrag("LeftButton")
  f.bg = f:CreateTexture(nil, "BACKGROUND")
  f.bg:SetAllPoints()
  f.bg:SetColorTexture(0.06, 0.07, 0.09, 1)
  f.edges = {}
  for i, e in ipairs({ { "TOPLEFT", "TOPRIGHT" }, { "BOTTOMLEFT", "BOTTOMRIGHT" }, { "TOPLEFT", "BOTTOMLEFT" }, { "TOPRIGHT", "BOTTOMRIGHT" } }) do
    local t = f:CreateTexture(nil, "BORDER")
    t:SetPoint(e[1]) t:SetPoint(e[2])
    if i < 3 then t:SetHeight(1) else t:SetWidth(1) end
    t:SetColorTexture(0.3, 0.3, 0.3, 0.9)
    f.edges[i] = t
  end
  f.label = f:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
  f.label:SetPoint("CENTER", 0, 0)
  f.label:SetShadowColor(0, 0, 0, 1)      -- keeps it readable without a background
  f.label:SetShadowOffset(1, -1)
  f:SetScript("OnDragStart", function(self)
    if opts().locked then return end
    self.moving = true
    self:StartMoving()
  end)
  f:SetScript("OnDragStop", function(self)
    if not self.moving then return end
    self.moving = nil
    self:StopMovingOrSizing()
    if self.SetUserPlaced then self:SetUserPlaced(false) end   -- our saved spot counts, not the game's
    if anchor(self) then place(self) end
  end)
  f:SetScript("OnMouseUp", function(_, mouse) if mouse == "RightButton" then D.menu() end end)
  f:SetScript("OnEnter", D.tooltip)
  f:SetScript("OnLeave", function() GameTooltip:Hide() end)
  place(f)
  D.style()
end

-- /biome and /biomes, unless the standalone addon has them.
local function slash()
  if D.standalone() then return end
  SLASH_GEARSWAPPERPLUSBIOME1 = "/biome"
  SLASH_GEARSWAPPERPLUSBIOME2 = "/biomes"
  SlashCmdList["GEARSWAPPERPLUSBIOME"] = function(msg)
    local rest = (msg or ""):lower():match("^%s*(.-)%s*$")
    if rest == "" then D.COMMANDS.strip()
    elseif rest == "reset" then reset()        -- as in Biomes Forever; fixes reset with /gsw biome reset
    else IS:BiomeSlash(rest) end
  end
end

IS:On("STATE", function() D.refresh() end)
IS:On("RULES", function() D.refresh() end)

local ev = CreateFrame("Frame")
for _, e in ipairs({ "PLAYER_LOGIN", "PLAYER_ENTERING_WORLD", "ZONE_CHANGED", "ZONE_CHANGED_INDOORS",
                     "ZONE_CHANGED_NEW_AREA", "ADDON_RESTRICTION_STATE_CHANGED" }) do
  pcall(ev.RegisterEvent, ev, e)
end
ev:SetScript("OnEvent", function(_, event)
  if not IS.char then IS:InitDB() end
  if event == "PLAYER_LOGIN" then
    slash()
    if D.isShown() and not D.standalone() then D.create() end
  elseif event == "PLAYER_ENTERING_WORLD" and C_Timer and C_Timer.After then
    C_Timer.After(1, function() D.refresh() end)   -- zone text can lag behind a loading screen
  end
  D.refresh()
end)
