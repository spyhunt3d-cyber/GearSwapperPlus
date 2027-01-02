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

-- A fishing pole: item class Weapon (2), subclass Fishing Pole (20), the same in every language.
function I.isFishingPole(item)
  local fn = (C_Item and C_Item.GetItemInfoInstant) or GetItemInfoInstant
  if not fn or not item then return false end
  local ok, _, _, _, _, _, class, sub = pcall(fn, item)
  return ok and class == 2 and sub == 20
end

function I.icon(item)
  local _, _, icon = instant(item)
  if icon then return icon end
  local fn = (C_Item and C_Item.GetItemIconByID) or GetItemIcon
  if fn and item then
    local ok, v = pcall(fn, item)
    if ok then return v end
  end
end

function I.refItem(ref)
  return ref and (ref.link or ref.id)
end

-- GetItemInfo moved to C_Item on newer clients; the global may be gone.
local function itemInfo(item)
  local fn = (C_Item and C_Item.GetItemInfo) or GetItemInfo
  if not fn or not item then return end
  local ok, name, link, quality = pcall(fn, item)
  if ok then return name, link, quality end
end

-- Ask the client to load an item's data; GET_ITEM_INFO_RECEIVED follows.
local requested = {}
function I.request(id)
  if not id or requested[id] then return end
  requested[id] = true
  if C_Item and C_Item.RequestLoadItemDataByID then pcall(C_Item.RequestLoadItemDataByID, id) end
end

-- Plain name: from the link ("[Name]") if we have one, else the item cache.
function I.plainName(ref)
  if not ref or ref.empty then return nil end
  local fromLink = ref.link and ref.link:match("%[(.-)%]")
  if fromLink and fromLink ~= "" then return fromLink end
  local name = itemInfo(ref.id)
  if name then return name end
  I.request(ref.id)
  return nil
end

local QUALITY_HEX = { [0] = "9d9d9d", "ffffff", "1eff00", "0070dd", "a335ee", "ff8000", "e6cc80", "00ccff" }

-- Quality colour as r, g, b (0-1): from the link's own colour code, else the
-- item's quality. nil while unknown.
function I.color(ref)
  if not ref or ref.empty then return nil end
  local hex = ref.link and ref.link:match("|c%x%x(%x%x%x%x%x%x)")
  if not hex then
    local q
    if C_Item and C_Item.GetItemQualityByID then
      local ok, v = pcall(C_Item.GetItemQualityByID, ref.id)
      if ok then q = v end
    end
    if q == nil then
      local _, _, quality = itemInfo(ref.link or ref.id)
      q = quality
    end
    if type(q) ~= "number" then I.request(ref.id) return nil end
    local c = ITEM_QUALITY_COLORS and ITEM_QUALITY_COLORS[q]
    if c and c.r then return c.r, c.g, c.b end
    hex = QUALITY_HEX[q]
    if not hex then return nil end
  end
  return tonumber(hex:sub(1, 2), 16) / 255, tonumber(hex:sub(3, 4), 16) / 255, tonumber(hex:sub(5, 6), 16) / 255
end

-- For chat: the link itself (coloured, clickable), else a coloured name.
function I.name(ref)
  if not ref then return "?" end
  if ref.empty then return "(empty)" end
  if ref.link then return ref.link end
  local n = I.plainName(ref)
  return n or ("item " .. tostring(ref.id))
end

-- An item's freshest link, so refs saved by id alone get one when it's known.
function I.linkOf(id)
  local _, link = itemInfo(id)
  return link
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

----------------------------------------------------------------------
-- Bank snapshot: the bank can only be read while it's open, so each visit
-- saves a list of its items (per character, IS.char.bank). Slot menus show
-- them as "in bank" so you know to take them out.
----------------------------------------------------------------------
local function plain(v)
  if issecretvalue and issecretvalue(v) then return nil end
  return v
end

-- Containers of the personal bank: bank tabs on newer clients, else the
-- bank's own slots and its bag slots.
function I.bankBags()
  local out = {}
  if C_Bank and C_Bank.FetchPurchasedBankTabIDs and Enum and Enum.BankType then
    local ok, ids = pcall(C_Bank.FetchPurchasedBankTabIDs, Enum.BankType.Character)
    if ok and type(plain(ids)) == "table" then
      for _, b in ipairs(ids) do
        if type(plain(b)) == "number" then out[#out + 1] = b end
      end
    end
  end
  if #out == 0 then
    out[1] = (Enum and Enum.BagIndex and Enum.BagIndex.Bank) or BANK_CONTAINER or -1
    local first = (NUM_BAG_SLOTS or 4) + 1
    for b = first, first + (NUM_BANKBAGSLOTS or 7) - 1 do out[#out + 1] = b end
  end
  return out
end

I.bankOpen = false

-- Read the open bank into IS.char.bank = { time, items = { { key, id, link } } }.
-- Returns false (and keeps the old list) if nothing could be read.
function I.snapshotBank()
  if not IS.char then return false end
  local items, seen, readable = {}, {}, false
  for _, bag in ipairs(I.bankBags()) do
    local ok, n = pcall(I.numSlots, bag)
    n = ok and plain(n) or 0
    if type(n) == "number" and n > 0 then
      readable = true
      for slot = 1, n do
        local ok2, link = pcall(I.bagLink, bag, slot)
        link = ok2 and plain(link) or nil
        if type(link) == "string" then
          local key = I.key(link)
          if key and not seen[key] then
            seen[key] = true
            items[#items + 1] = { key = key, id = I.parse(link), link = link }
          end
        end
      end
    end
  end
  if not readable then return false end
  IS.char.bank = { time = time and time() or 0, items = items }
  if IS.Fire then IS:Fire("BANK") end
  return true
end

-- Saved bank items, minus any you now carry (key -> entry).
function I.bankItems()
  local b = IS.char and IS.char.bank
  return b and b.items or {}
end

local bankFrame = CreateFrame and CreateFrame("Frame")
if bankFrame then
  for _, ev in ipairs({ "BANKFRAME_OPENED", "BANKFRAME_CLOSED", "PLAYERBANKSLOTS_CHANGED",
                        "BANK_TABS_CHANGED", "BAG_UPDATE_DELAYED" }) do
    pcall(bankFrame.RegisterEvent, bankFrame, ev)
  end
  local pending = false
  local function later()
    if pending then return end
    pending = true
    local function run() pending = false if I.bankOpen then I.snapshotBank() end end
    if C_Timer and C_Timer.After then C_Timer.After(0.3, run) else run() end
  end
  bankFrame:SetScript("OnEvent", function(_, event)
    if event == "BANKFRAME_OPENED" then I.bankOpen = true later()
    elseif event == "BANKFRAME_CLOSED" then I.bankOpen = false
    elseif I.bankOpen then later() end
  end)
end

----------------------------------------------------------------------
-- Enchants (including armor kits and weapon chains: the permanent enchant
-- slot) and temporary weapon enchants (oils, stones), read from tooltips.
----------------------------------------------------------------------
local enchantCache = {}

local function lineType(name)
  local E = Enum and Enum.TooltipDataLineType
  return E and E[name]
end

-- The enchant text from tooltip lines: "Enchanted: +8 Armor" -> "+8 Armor".
local function enchantFromLines(lines, wantTemp)
  local perm, temp = lineType("ItemEnchantmentPermanent"), lineType("ItemEnchantmentTemporary")
  for _, l in ipairs(lines or {}) do
    local text = l.leftText
    if type(text) == "string" and not (issecretvalue and issecretvalue(text)) then
      local stripped = text:match("^" .. (ENCHANTED_TOOLTIP_LINE and ENCHANTED_TOOLTIP_LINE:gsub("%%s", "(.+)") or "Enchanted: (.+)") .. "$")
        or text:match("^Enchanted: (.+)$")
      if wantTemp then
        if temp and l.type == temp then return (text:gsub("%s*%(%d+.-%)$", "")) end
      else
        if perm and l.type == perm then return stripped or text end
        if stripped then return stripped end
      end
    end
  end
end

-- Permanent enchant of an item link, or nil (none / not readable yet).
function I.enchant(link)
  if type(link) ~= "string" then return nil end
  local key = I.key(link)
  local _, ench = I.parse(link)
  if not ench or ench == 0 then return nil end
  if enchantCache[key] ~= nil then return enchantCache[key] or nil end
  local text
  if C_TooltipInfo and C_TooltipInfo.GetHyperlink then
    local ok, data = pcall(C_TooltipInfo.GetHyperlink, link)
    if ok and type(data) == "table" then text = enchantFromLines(data.lines) end
  end
  -- older-style tooltips show the enchant as a plain green line: compare the
  -- enchanted item's tooltip with the bare item's and take the extra line
  if not text and C_TooltipInfo and C_TooltipInfo.GetHyperlink then
    local id = I.parse(link)
    local ok1, withE = pcall(C_TooltipInfo.GetHyperlink, link)
    local ok2, bare = pcall(C_TooltipInfo.GetHyperlink, "item:" .. id)
    if ok1 and ok2 and type(withE) == "table" and type(bare) == "table" and withE.lines and bare.lines and #bare.lines > 0 then
      local seen = {}
      for _, l in ipairs(bare.lines) do if type(l.leftText) == "string" then seen[l.leftText] = true end end
      for _, l in ipairs(withE.lines) do
        local t = l.leftText
        if type(t) == "string" and t ~= "" and not seen[t] and not (issecretvalue and issecretvalue(t))
           and not t:find("^Durability") and not t:find("^Requires") and not t:find("^Sell") then
          text = t:gsub("^Enchanted: ", "")
          break
        end
      end
    end
  end
  if text then enchantCache[key] = text end
  return text or "Enchanted"
end

-- Temporary enchant on a worn item (weapons): "Brilliant Wizard Oil", or nil.
function I.tempEnchant(inv)
  if not (C_TooltipInfo and C_TooltipInfo.GetInventoryItem) then return nil end
  local ok, data = pcall(C_TooltipInfo.GetInventoryItem, "player", inv)
  if ok and type(data) == "table" then return enchantFromLines(data.lines, true) end
end

-- Temporary enchant (poison, oil) on an item in the bags, or nil.
function I.bagTempEnchant(bag, slot)
  if not (C_TooltipInfo and C_TooltipInfo.GetBagItem) then return nil end
  local ok, data = pcall(C_TooltipInfo.GetBagItem, bag, slot)
  if ok and type(data) == "table" then return enchantFromLines(data.lines, true) end
end
