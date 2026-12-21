-- UI/Minimap.lua: minimap button. Left-click: window. Right-click: pause / resume.
-- Drag: move around the minimap. /gsw minimap hides or shows it.
-- Named like a LibDBIcon button so minimap button bags (EllesmereUI) collect it.
local _, IS = ...
IS = IS or {}

local MM = {}
IS.Minimap = MM

local ICON = "Interface\\AddOns\\GearSwapperPlus\\Art\\minimap"   -- round badge, 64x64
local button

local function opts()
  IS.db.minimap = IS.db.minimap or { angle = 200, hidden = false }
  return IS.db.minimap
end

-- A button bag that reparented the button places it itself.
local function inBag()
  local p = button and button:GetParent()
  return p ~= nil and p ~= Minimap
end

local function place()
  if not button or not Minimap or inBag() then return end
  local a = math.rad(opts().angle or 200)
  local r = (Minimap:GetWidth() or 140) / 2 + 10
  button:ClearAllPoints()
  button:SetPoint("CENTER", Minimap, "CENTER", math.cos(a) * r, math.sin(a) * r)
end

local function follow()
  local mx, my = Minimap:GetCenter()
  local cx, cy = GetCursorPosition()
  local s = Minimap:GetEffectiveScale()
  local deg = math.deg(math.atan2(cy / s - my, cx / s - mx))
  opts().angle = math.floor(deg % 360 + 0.5)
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
  GameTooltip:AddLine("Drag: Move", 0.6, 0.62, 0.66)
  GameTooltip:Show()
end

function MM.build()
  if button or not Minimap then return end
  local b = CreateFrame("Button", "LibDBIcon10_GearSwapperPlus", Minimap)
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
  b:SetScript("OnClick", function(_, mouse)
    if mouse == "RightButton" then IS:SetPaused(not IS.char.paused) else IS.UI:Toggle() end
  end)
  b:SetScript("OnDragStart", function(self)
    if inBag() then return end
    self:SetScript("OnUpdate", follow)
  end)
  b:SetScript("OnDragStop", function(self) self:SetScript("OnUpdate", nil) end)
  b:SetScript("OnEnter", tooltip)
  b:SetScript("OnLeave", function() GameTooltip:Hide() end)
  IS:On("STATE", function() MM.refresh() end)
  place()
  MM.refresh()
end

function MM.refresh()
  if not button then return end
  if opts().hidden then button:Hide() else button:Show() end
  button.icon:SetDesaturated(IS.char and IS.char.paused and true or false)
end

function MM.toggle()
  opts().hidden = not opts().hidden
  MM.refresh()
  IS:Print(opts().hidden and "minimap button hidden (/gsw minimap to show it)." or "minimap button shown.")
end

local ev = CreateFrame("Frame")
ev:RegisterEvent("PLAYER_LOGIN")
ev:SetScript("OnEvent", function() if IS.db then pcall(MM.build) end end)
