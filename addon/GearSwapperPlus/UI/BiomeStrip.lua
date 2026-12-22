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

function D.refresh(ctx)
  local f = D.frame
  if not (f and D.isShown()) then return end
  local t = D.text(ctx or IS.Conditions.context())
  if t == f.now then return end
  f.now = t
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

function D.menu()
  local f = D.frame
  GameTooltip:Hide()
  IS.UI.openMenu(f, {
    { title = true, text = "Biome Strip" },
    { value = "fix", text = "Fix Biomes..." },
    { value = "lock", text = "Lock Position", checked = opts().locked, box = true },
    { value = "reset", text = "Put Back Under the Minimap" },
    { value = "hide", text = "Hide the Strip" },
  }, function(v)
    if v == "fix" then IS.UI.biomeMenu(f)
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
  local edge = f:CreateTexture(nil, "BACKGROUND")
  edge:SetAllPoints()
  edge:SetColorTexture(0.3, 0.3, 0.3, 0.9)
  local bg = f:CreateTexture(nil, "BORDER")
  bg:SetPoint("TOPLEFT", 1, -1)
  bg:SetPoint("BOTTOMRIGHT", -1, 1)
  bg:SetColorTexture(0.06, 0.07, 0.09, 1)
  f.label = f:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
  f.label:SetPoint("CENTER", 0, 0)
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
    local point, _, rel, x, y = self:GetPoint()
    opts().point = { point, rel, x, y }
  end)
  f:SetScript("OnMouseUp", function(_, mouse) if mouse == "RightButton" then D.menu() end end)
  f:SetScript("OnEnter", D.tooltip)
  f:SetScript("OnLeave", function() GameTooltip:Hide() end)
  place(f)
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
