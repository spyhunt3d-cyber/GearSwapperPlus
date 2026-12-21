-- Items.lua: item references, where the player's items are, and the raw moves.
-- An item ref is { key = "itemId:enchantId", id = itemId, link = itemLink },
-- or { empty = true } for "nothing in this slot". The enchant is part of the
-- key so two copies of the same boots (one with spurs) stay apart.
local _, IS = ...
IS = IS or {}

local I = {}
IS.Items = I

----------------------------------------------------------------------
-- Keys and refs
----------------------------------------------------------------------
function I.parse(link)
  if type(link) == "number" then return link, 0 end
  local s = tostring(link or "")
  local id, ench = s:match("item:(%-?%d+):?(%-?%d*)")
  id = tonumber(id)
  if not id then id = tonumber(s:match("^(%d+)")) end
  return id, tonumber(ench) or 0
end

function I.key(link)
  local id, ench = I.parse(link)
  if not id then return nil end
  return id .. ":" .. ench
end

function I.ref(link)
  if not link then return { empty = true } end
  local id = I.parse(link)
  if not id then return { empty = true } end
  return { key = I.key(link), id = id, link = type(link) == "string" and link or nil }
end

function I.sameRef(a, b)
  if not a or not b then return false end
  if a.empty or b.empty then return (a.empty and b.empty) and true or false end
  return a.key == b.key
end

----------------------------------------------------------------------
-- Item info (works on uncached items through GetItemInfoInstant)
----------------------------------------------------------------------
local function instant(item)
  local fn = (C_Item and C_Item.GetItemInfoInstant) or GetItemInfoInstant
  if not fn or not item then return end
  local ok, id, _, _, loc, icon = pcall(fn, item)
  if ok then return id, loc, icon end
end

function I.equipLoc(item)
  local _, loc = instant(item)
  return loc
end

function I.icon(item)
  local _, _, icon = instant(item)
  if icon then return icon end
  if GetItemIcon and item then return GetItemIcon(item) end
end

function I.refItem(ref)
  return ref and (ref.link or ref.id)
end

function I.name(ref)
  if not ref then return "?" end
  if ref.empty then return "(empty)" end
  if ref.link then return ref.link end
  local n = GetItemInfo and GetItemInfo(ref.id)
  return n or ("item " .. tostring(ref.id))
end

----------------------------------------------------------------------
-- Container API (C_Container on newer clients, globals on older)
----------------------------------------------------------------------
local CC = C_Container

function I.bags()
  local last = NUM_BAG_SLOTS or 4
  local out = {}
  for b = 0, last do out[#out + 1] = b end
  return out
end

function I.numSlots(bag)
  if CC and CC.GetContainerNumSlots then return CC.GetContainerNumSlots(bag) or 0 end
  return GetContainerNumSlots and GetContainerNumSlots(bag) or 0
end

function I.bagLink(bag, slot)
  if CC and CC.GetContainerItemLink then return CC.GetContainerItemLink(bag, slot) end
  return GetContainerItemLink and GetContainerItemLink(bag, slot)
end

function I.bagLocked(bag, slot)
  if CC and CC.GetContainerItemInfo then
    local info = CC.GetContainerItemInfo(bag, slot)
    return info and info.isLocked and true or false
  end
  if GetContainerItemInfo then
    local _, _, locked = GetContainerItemInfo(bag, slot)
    return locked and true or false
  end
  return false
end

-- Only general bags (family 0) take gear.
function I.bagFamily(bag)
  if CC and CC.GetContainerNumFreeSlots then
    local _, fam = CC.GetContainerNumFreeSlots(bag)
    return fam or 0
  end
  if GetContainerNumFreeSlots then
    local _, fam = GetContainerNumFreeSlots(bag)
    return fam or 0
  end
  return 0
end

function I.pickupBag(bag, slot)
  if CC and CC.PickupContainerItem then return CC.PickupContainerItem(bag, slot) end
  return PickupContainerItem(bag, slot)
end

function I.invLink(inv)
  return GetInventoryItemLink and GetInventoryItemLink("player", inv)
end

function I.invLocked(inv)
  return IsInventoryItemLocked and IsInventoryItemLocked(inv) and true or false
end

----------------------------------------------------------------------
-- Where everything is
----------------------------------------------------------------------
-- Every item the player carries: { key, id, link, inv } or { key, id, link, bag, slot }.
function I.scan()
  local list = {}
  for _, s in ipairs(IS.Slots.LIST) do
    local link = I.invLink(s.id)
    if link then
      local id = I.parse(link)
      list[#list + 1] = { key = I.key(link), id = id, link = link, inv = s.id }
    end
  end
  for _, bag in ipairs(I.bags()) do
    for slot = 1, I.numSlots(bag) do
      local link = I.bagLink(bag, slot)
      if link then
        local id = I.parse(link)
        list[#list + 1] = { key = I.key(link), id = id, link = link, bag = bag, slot = slot }
      end
    end
  end
  return list
end

-- Best place to take `ref` from: the same key (item + enchant) first, then the
-- same item id. `used` holds entries already taken this pass. `prefer` is an
-- inventory slot to favour (the slot being filled).
function I.find(list, ref, used, prefer)
  if not ref or ref.empty then return nil end
  local exact, loose
  for _, e in ipairs(list) do
    if not used[e] then
      if e.key == ref.key then
        if e.inv == prefer then return e end
        exact = exact or e
      elseif e.id == ref.id then
        if e.inv == prefer or not loose then loose = e end
      end
    end
  end
  return exact or loose
end

-- A free slot in a general bag, skipping the ones in `taken` ("bag:slot").
function I.freeSlot(taken)
  for _, bag in ipairs(I.bags()) do
    if I.bagFamily(bag) == 0 then
      for slot = 1, I.numSlots(bag) do
        if not I.bagLink(bag, slot) and not taken[bag .. ":" .. slot] then
          return bag, slot
        end
      end
    end
  end
end
