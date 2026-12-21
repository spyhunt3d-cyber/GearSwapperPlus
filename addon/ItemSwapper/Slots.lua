-- Slots.lua: every equipment slot, which item types fit it, and the order swaps run in.
local _, IS = ...
IS = IS or {}

local S = {}
IS.Slots = S

-- Inventory slot ids are fixed in the Classic client. GetInventorySlotInfo only
-- supplies the empty-slot texture. Ammo (0) is listed but never swapped.
S.LIST = {
  { id = 1,  token = "HeadSlot",          name = "Head" },
  { id = 2,  token = "NeckSlot",          name = "Neck" },
  { id = 3,  token = "ShoulderSlot",      name = "Shoulder" },
  { id = 15, token = "BackSlot",          name = "Back" },
  { id = 5,  token = "ChestSlot",         name = "Chest" },
  { id = 4,  token = "ShirtSlot",         name = "Shirt" },
  { id = 19, token = "TabardSlot",        name = "Tabard" },
  { id = 9,  token = "WristSlot",         name = "Wrist" },
  { id = 10, token = "HandsSlot",         name = "Hands" },
  { id = 6,  token = "WaistSlot",         name = "Waist" },
  { id = 7,  token = "LegsSlot",          name = "Legs" },
  { id = 8,  token = "FeetSlot",          name = "Feet" },
  { id = 11, token = "Finger0Slot",       name = "Finger 1" },
  { id = 12, token = "Finger1Slot",       name = "Finger 2" },
  { id = 13, token = "Trinket0Slot",      name = "Trinket 1" },
  { id = 14, token = "Trinket1Slot",      name = "Trinket 2" },
  { id = 16, token = "MainHandSlot",      name = "Main Hand" },
  { id = 17, token = "SecondaryHandSlot", name = "Off Hand" },
  { id = 18, token = "RangedSlot",        name = "Ranged" },
}

S.AMMO = 0
S.byId = {}
for _, s in ipairs(S.LIST) do
  S.byId[s.id] = s
  -- the character sheet's own names (HEADSLOT, SECONDARYHANDSLOT, FINGER0SLOT_UNIQUE...),
  -- so they match the game and its language; the English above is the fallback
  local g = s.token:upper()
  local text = _G[g .. "_UNIQUE"] or _G[g]
  if type(text) == "string" and text ~= "" then
    if not _G[g .. "_UNIQUE"] and (s.id >= 11 and s.id <= 14) then text = text .. " " .. ((s.id % 2 == 1) and 1 or 2) end
    s.name = text
  end
  if GetInventorySlotInfo then
    local ok, _, tex = pcall(GetInventorySlotInfo, s.token)
    if ok then s.emptyTexture = tex end
  end
end

function S.name(id)
  local s = S.byId[id]
  return s and s.name or ("Slot " .. tostring(id))
end

-- Swap order: main hand before off hand (a two-hander frees the off hand),
-- weapons first because they are the only slots allowed in combat.
S.ORDER = { 16, 17, 18, 1, 2, 3, 15, 5, 4, 19, 9, 10, 6, 7, 8, 11, 12, 13, 14 }

-- The game allows weapon swaps in combat; armor waits until combat ends.
S.WEAPON = { [16] = true, [17] = true, [18] = true }

-- Slots that can hold the same item, so a swap may come from the other one.
S.PAIR = { [11] = 12, [12] = 11, [13] = 14, [14] = 13, [16] = 17, [17] = 16 }

-- Item equip location -> slots it fits.
S.EQUIP_LOC = {
  INVTYPE_HEAD = { 1 }, INVTYPE_NECK = { 2 }, INVTYPE_SHOULDER = { 3 }, INVTYPE_BODY = { 4 },
  INVTYPE_CHEST = { 5 }, INVTYPE_ROBE = { 5 }, INVTYPE_WAIST = { 6 }, INVTYPE_LEGS = { 7 },
  INVTYPE_FEET = { 8 }, INVTYPE_WRIST = { 9 }, INVTYPE_HAND = { 10 },
  INVTYPE_FINGER = { 11, 12 }, INVTYPE_TRINKET = { 13, 14 }, INVTYPE_CLOAK = { 15 },
  INVTYPE_WEAPON = { 16, 17 }, INVTYPE_2HWEAPON = { 16 }, INVTYPE_WEAPONMAINHAND = { 16 },
  INVTYPE_WEAPONOFFHAND = { 17 }, INVTYPE_SHIELD = { 17 }, INVTYPE_HOLDABLE = { 17 },
  INVTYPE_RANGED = { 18 }, INVTYPE_RANGEDRIGHT = { 18 }, INVTYPE_THROWN = { 18 }, INVTYPE_RELIC = { 18 },
  INVTYPE_TABARD = { 19 }, INVTYPE_AMMO = { 0 },
}

-- Does an item with this equip location go in this slot? Unknown locations
-- (item not cached yet) are allowed; the game refuses a bad equip anyway.
function S.fits(equipLoc, id)
  if not equipLoc or equipLoc == "" then return false end
  local list = S.EQUIP_LOC[equipLoc]
  if not list then return false end
  for _, v in ipairs(list) do
    if v == id then return true end
  end
  return false
end
