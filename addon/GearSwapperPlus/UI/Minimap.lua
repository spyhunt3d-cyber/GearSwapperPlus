-- UI/Minimap.lua: minimap button. Left-click: window. Right-click: pause / resume.
-- Drag: move around the minimap. /gsw minimap hides or shows it.
-- Made by LibDBIcon when it's loaded, so minimap button drawers (Leatrix Plus) collect it.
local _, IS = ...
IS = IS or {}

local MM = {}
IS.Minimap = MM

local ICON = "Interface\\AddOns\\GearSwapperPlus\\Art\\minimap"   -- round badge, 64x64
local NAME = "GearSwapperPlus"
local button

-- { minimapPos = degrees, hide }: LibDBIcon's own field names
local function opts()
  local o = IS.db.minimap or {}
  IS.db.minimap = o
  if o.angle then o.minimapPos, o.angle = o.angle, nil end             -- up to 0.12.0
  if o.hidden ~= nil then o.hide, o.hidden = o.hidden or nil, nil end
  o.minimapPos = o.minimapPos or 200
  return o
end

-- A button bag that reparented the button places it itself.
local function inBag()
  local p = button and button:GetParent()
  return p ~= nil and p ~= Minimap
end

local function place()
  if not button or not Minimap or inBag() then return end
  local a = math.rad(opts().minimapPos)
  local r = (Minimap:GetWidth() or 140) / 2 + 10
  button:ClearAllPoints()
  button:SetPoint("CENTER", Minimap, "CENTER", math.cos(a) * r, math.sin(a) * r)
end

local function follow()
  local mx, my = Minimap:GetCenter()
  local cx, cy = GetCursorPosition()
  local s = Minimap:GetEffectiveScale()
  local deg = math.deg(math.atan2(cy / s - my, cx / s - mx))
  opts().minimapPos = math.floor(deg % 360 + 0.5)
  place()
end

local function tooltip(self)
  GameTooltip:SetOwner(self, "ANCHOR_LEFT")
  GameTooltip:AddLine("GearSwapper+")
  local E = IS.Engine
  if IS.char and IS.char.paused then
    GameTooltip:AddLine("Paused", 0.95, 0.4, 0.4)
  else
    local names = {}
    for _, r in ipairs(E.active or {}) do names[#names + 1] = r.name end
    GameTooltip:AddLine(#names > 0 and ("Active Rules: " .. table.concat(names, ", ")) or ("Wearing " .. IS:Set().name), 1, 1, 1)
  end
  if (E.held or 0) > 0 then GameTooltip:AddLine(E.held .. (E.held == 1 and " swap" or " swaps") .. " after combat", 1, 0.82, 0.2) end
  GameTooltip:AddLine(" ")
  GameTooltip:AddLine("Left-Click: Open Window", 0.6, 0.62, 0.66)
  GameTooltip:AddLine("Right-Click: Pause / Resume", 0.6, 0.62, 0.66)
  if not inBag() then GameTooltip:AddLine("Drag: Move", 0.6, 0.62, 0.66) end
  GameTooltip:Show()
end

local function click(_, mouse)
  if mouse == "RightButton" then IS:SetPaused(not IS.char.paused) else IS.UI:Toggle() end
end

----------------------------------------------------------------------
-- LibDBIcon: minimap button drawers (Leatrix Plus and others) list the buttons
-- registered with that library, so a button of our own never gets in. If any
-- addon loaded the library (the drawers bring it), the button is made by it;
-- without it we make our own. Both use the same saved table: minimapPos, hide.
----------------------------------------------------------------------
local function library()
  local lib = type(LibStub) == "table" and LibStub("LibDBIcon-1.0", true) or nil
  return lib and lib.Register and lib.GetMinimapButton and lib or nil
end

local function register()
  local lib = library()
  if button or not lib or lib:GetMinimapButton(NAME) then return end
  lib:Register(NAME, {
    type = "launcher",
    icon = ICON,
    -- the library trims 5% off each side: start that much outside, so the rim shows
    iconCoords = { -1 / 18, 19 / 18, -1 / 18, 19 / 18 },
    OnClick = click,
    OnEnter = tooltip,
    OnLeave = function() if GameTooltip then GameTooltip:Hide() end end,
  }, opts())
  local b = lib:GetMinimapButton(NAME)
  if not b then return end
  button, MM.button, MM.viaLibrary = b, b, true
  -- the badge is round with its own rim: hide the library's border and background
  local hl = b.GetHighlightTexture and b:GetHighlightTexture()
  for _, r in ipairs({ b:GetRegions() }) do
    if r ~= b.icon and r ~= hl then r:Hide() end
  end
  b.icon:ClearAllPoints()
  b.icon:SetAllPoints()
  IS:On("STATE", function() MM.refresh() end)
  MM.refresh()
  return b
end

local function setShown(on)
  if not button then return end
  -- the library's Show also moves the button to the minimap: not from a drawer
  if on and MM.viaLibrary and not inBag() then library():Show(NAME)
  else button:SetShown(on and true or false) end
end

function MM.isShown() return IS.db ~= nil and not opts().hide end

function MM.build()
  if button or not Minimap then return end
  if register() then return end
  local b = CreateFrame("Button", "LibDBIcon10_" .. NAME, Minimap)
  button = b
  b:SetSize(32, 32)
  b:SetFrameStrata("MEDIUM")
  b:SetFrameLevel(8)
  b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
  b:RegisterForDrag("LeftButton")
  -- the badge is round with its own gold rim, so no Blizzard border (as in PEL)
  b.icon = b:CreateTexture(nil, "ARTWORK")
  b.icon:SetTexture(ICON)
  b.icon:SetAllPoints()
  b:SetHighlightTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight")
  local hl = b.GetHighlightTexture and b:GetHighlightTexture()
  if hl then hl:ClearAllPoints() hl:SetPoint("TOPLEFT", 1, -1) hl:SetPoint("BOTTOMRIGHT", -1, 1) hl:SetBlendMode("ADD") end
  -- pressed: nudge the badge down a pixel
  b:SetScript("OnMouseDown", function(self) self.icon:SetPoint("TOPLEFT", 1, -1) self.icon:SetPoint("BOTTOMRIGHT", 1, -1) end)
  b:SetScript("OnMouseUp", function(self) self.icon:ClearAllPoints() self.icon:SetAllPoints() end)
  b:SetScript("OnClick", click)
  b:SetScript("OnDragStart", function(self)
    if inBag() then return end
    self:SetScript("OnUpdate", follow)
  end)
  b:SetScript("OnDragStop", function(self) self:SetScript("OnUpdate", nil) end)
  b:SetScript("OnEnter", tooltip)
  b:SetScript("OnLeave", function() GameTooltip:Hide() end)
  IS:On("STATE", function() MM.refresh() end)
  place()
  setShown(not opts().hide)
  MM.refresh()
end

function MM.refresh()
  if not button then return end
  button.icon:SetDesaturated(IS.char and IS.char.paused and true or false)
end

function MM.toggle()
  opts().hide = not opts().hide or nil
  setShown(not opts().hide)
  IS:Print(opts().hide and "minimap button hidden (/gsw minimap to show it)." or "minimap button shown.")
end

local ev = CreateFrame("Frame")
ev:RegisterEvent("ADDON_LOADED")
ev:RegisterEvent("PLAYER_LOGIN")
ev:SetScript("OnEvent", function(_, event)
  -- as soon as the library is there, so the button exists before a drawer collects
  if event == "ADDON_LOADED" then
    if not button and IS.db and Minimap then pcall(register) end
    return
  end
  if IS.db then pcall(MM.build) end
end)
