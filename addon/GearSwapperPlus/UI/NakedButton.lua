-- UI/NakedButton.lua: the Birthday Suit button on your screen. One click takes
-- off everything that can lose durability (Rules.setNaked), another puts it back.
-- Drag to move, right-click for a key, lock, size and hide. Not a protected
-- button: the swaps go through the engine, armor after combat.
local _, IS = ...
IS = IS or {}

local N = {}
IS.NakedUI = N

local B = IS.TrinketUI
local K = B.kit
local C, setColor, border, recolor, text, allowed = K.C, K.setColor, K.border, K.recolor, K.text, K.allowed

local SIZE = 40
local ICON = "Interface\\Icons\\INV_Chest_Cloth_17"
local SIZES = { { "Small", 0.8 }, { "Normal", 1 }, { "Large", 1.3 }, { "Extra Large", 1.6 } }

function N.opts()
  local c = IS.char
  c.nakedButton = c.nakedButton or {}
  local o = c.nakedButton
  o.scale = o.scale or 1
  return o
end

local function inCombat() return InCombatLockdown and InCombatLockdown() end

local function place(b)
  local o = N.opts()
  b:SetScale(o.scale)
  b:ClearAllPoints()
  if o.x and o.y then b:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", o.x / o.scale, o.y / o.scale)
  else b:SetPoint("CENTER", UIParent, "CENTER", 0, -220 / o.scale) end
end

local function stopMove(b)
  if not b.moving then return end
  b.moving = nil
  b:StopMovingOrSizing()
  local s, left, top = tonumber(b:GetScale()) or 1, tonumber(b:GetLeft()), tonumber(b:GetTop())
  if left and top then
    local o = N.opts()
    o.x, o.y = left * s, top * s
  end
end

local function tooltip(b)
  local on = IS.Rules.isNaked()
  GameTooltip:SetOwner(b, "ANCHOR_NONE")
  GameTooltip:SetPoint("TOPRIGHT", b, "TOPLEFT", -6, 0)
  if on then
    GameTooltip:AddLine("Dress Up")
    GameTooltip:AddLine("Birthday Suit is on. Click to put your gear back on.", 1, 1, 1, true)
  else
    GameTooltip:AddLine("Birthday Suit")
    GameTooltip:AddLine("Take off everything that can lose durability, so dying costs no repairs. Click again to dress up.", 1, 1, 1, true)
    GameTooltip:AddLine("Neck, rings, trinkets, shirt and tabard stay on. Needs free bag space. Armor waits until combat ends.", 0.6, 0.62, 0.66, true)
  end
  GameTooltip:AddLine("Click: " .. (on and "Dress Up" or "Undress") .. "." .. (N.opts().locked and "" or " Drag: Move.") .. " Right-Click: Options.", 0.6, 0.62, 0.66)
  GameTooltip:Show()
end

local function build()
  local b = CreateFrame("Button", "GearSwapperPlusNaked", UIParent)
  b:SetSize(SIZE, SIZE)
  b:SetFrameStrata("MEDIUM")
  b:SetMovable(true)
  b:SetClampedToScreen(true)
  b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
  b:RegisterForDrag("LeftButton")
  K.dress(b)
  b.icon:SetTexture(ICON)
  b.key = text(b.over, 11, C.white)
  b.key:SetPoint("TOPRIGHT", -2, -3)
  b.state = text(b.over, 10, C.gold)
  b.state:SetPoint("BOTTOM", 0, 3)
  b:SetScript("OnClick", function(self, mouse)
    if mouse == "RightButton" then GameTooltip:Hide() N.menu(self) return end
    IS.Rules.setNaked(not IS.Rules.isNaked())
    if self:IsMouseOver() then tooltip(self) end
  end)
  b:SetScript("OnEnter", function(self) if not self.moving then recolor(self.edges, C.accent) tooltip(self) end end)
  b:SetScript("OnLeave", function(self) N.refresh() GameTooltip:Hide() end)
  b:SetScript("OnDragStart", function(self)
    if N.opts().locked then return end
    GameTooltip:Hide()
    self.moving = true
    self:StartMoving()
  end)
  b:SetScript("OnDragStop", stopMove)
  N.button = b
  place(b)
end

-- The key clicks the button. Bindings can't change in combat: it waits.
function N.applyKey()
  if not N.button then return end
  if inCombat() then N.pending = true return end
  N.pending = false
  ClearOverrideBindings(N.button)
  local o = N.opts()
  if o.on and o.key then SetOverrideBindingClick(N.button, true, o.key, "GearSwapperPlusNaked", "LeftButton") end
end

function N.setKey(key)
  local replaced
  if key then
    local t = IS.Trinkets.opts()
    for _, inv in ipairs(IS.Trinkets.SLOTS) do if t[inv].key == key then t[inv].key = nil end end
    if IS.Weapons.opts().key == key then IS.Weapons.opts().key = nil end
    local action = GetBindingAction and GetBindingAction(key)
    if action and action ~= "" then replaced = (GetBindingName and GetBindingName(action)) or action end
  end
  N.opts().key = key
  return replaced
end

function N.refresh()
  local b = N.button
  if not b or not b:IsShown() then return end
  local on = IS.Rules.isNaked()
  b.icon:SetDesaturated(on)
  b.state:SetText(on and "OFF" or "")
  recolor(b.edges, on and C.gold or C.line)
  b.key:SetText(IS.Trinkets.shortKey(N.opts().key))
end

function N.apply()
  if not IS.char then return end
  local o = N.opts()
  if o.on and not N.button then build() end
  if not N.button then return end
  N.button:SetShown(o.on and true or false)
  N.applyKey()
  N.refresh()
end

function N.isShown() return IS.char ~= nil and N.opts().on == true end

function N.setShown(on)
  N.opts().on = on and true or false
  N.apply()
end

function N.menu(b)
  local o = N.opts()
  local opts = {
    { title = true, text = "Birthday Suit" },
    { value = "key", text = o.key and ("Change Key (" .. o.key .. ")") or "Set a Key..." },
  }
  if o.key then opts[#opts + 1] = { value = "nokey", text = "Remove Key" } end
  opts[#opts + 1] = { value = "locked", text = "Lock Position", checked = o.locked, box = true }
  opts[#opts + 1] = { value = "off", text = "Hide This Button" }
  opts[#opts + 1] = { title = true, text = "Size" }
  for _, s in ipairs(SIZES) do opts[#opts + 1] = { value = s[2], text = s[1], checked = math.abs(o.scale - s[2]) < 0.01 } end
  IS.UI.openMenu(b, opts, function(v)
    if v == "key" then
      B.askKey(nil, { name = "Birthday Suit", label = "Birthday Suit button", set = N.setKey, apply = N.apply })
    elseif v == "nokey" then
      if not allowed() then return end
      N.setKey(nil) N.apply()
    elseif v == "locked" then o.locked = not o.locked N.menu(b)
    elseif v == "off" then
      N.setShown(false)
      IS:Print("Birthday Suit button hidden. /gsw naked button brings it back.")
    elseif type(v) == "number" then
      o.scale = v
      place(b)
      N.menu(b)
    end
  end)
end

IS:On("RULES", function() N.refresh() end)

local ev = CreateFrame("Frame")
ev:RegisterEvent("PLAYER_LOGIN")
ev:RegisterEvent("PLAYER_REGEN_ENABLED")
ev:SetScript("OnEvent", function(_, event)
  if event == "PLAYER_LOGIN" then N.apply()
  elseif N.pending then N.applyKey() end
end)
