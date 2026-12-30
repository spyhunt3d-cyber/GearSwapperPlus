-- Rules.lua: create, edit and order rules. A rule:
--   { id, name, enabled, match = "all"|"any", conditions = { ... },
--     slots = { [invSlot] = item ref }, outfit = outfit id or nil, icon = texture or nil }
-- A rule wearing an outfit takes the outfit's slots, with its own slots on top.
-- Rules are ordered: when two active rules both set a slot, the higher one wins.
local _, IS = ...
IS = IS or {}

local R = {}
IS.Rules = R

local function changed() IS:Fire("RULES") end

function R.list() return IS.char.rules end

function R.get(id)
  for i, r in ipairs(IS.char.rules) do
    if r.id == id then return r, i end
  end
end

function R.new(name)
  local c = IS.char
  local id = c.nextId
  c.nextId = id + 1
  local r = { id = id, name = name or ("Rule " .. id), enabled = true, match = "all", conditions = {}, slots = {} }
  table.insert(c.rules, r)
  changed()
  return r
end

function R.delete(id)
  local _, i = R.get(id)
  if i then table.remove(IS.char.rules, i) changed() end
end

function R.move(id, delta)
  local _, i = R.get(id)
  local list = IS.char.rules
  local j = i and i + delta
  if not j or j < 1 or j > #list then return false end
  list[i], list[j] = list[j], list[i]
  changed()
  return true
end

-- Move a rule to place `to` in the list (1 = top), the others shifting along.
function R.moveTo(id, to)
  local list = IS.char.rules
  local rule, i = R.get(id)
  if not i then return false end
  to = math.max(1, math.min(#list, math.floor(tonumber(to) or i)))
  if to == i then return false end
  table.remove(list, i)
  table.insert(list, to, rule)
  changed()
  return true
end

-- Move a rule to just above another one.
function R.moveAbove(id, otherId)
  local list = IS.char.rules
  local rule, i = R.get(id)
  local _, j = R.get(otherId)
  if not i or not j or i < j then return false end
  table.remove(list, i)
  table.insert(list, j, rule)
  changed()
  return true
end

function R.rename(rule, name)
  name = tostring(name or ""):gsub("^%s+", ""):gsub("%s+$", "")
  if name == "" then return end
  rule.name = name
  changed()
end

function R.setEnabled(rule, on)
  rule.enabled = on and true or false
  changed()
end

-- Minimap tracking the rule switches to (spell id), or nil.
function R.setTracking(rule, spellID)
  rule.tracking = spellID
  changed()
end

-- Ask first: the rule's swaps wait for a click on the floating button.
function R.setAsk(rule, on)
  rule.ask = on and true or nil
  changed()
end

function R.setMatch(rule, m)
  rule.match = (m == "any") and "any" or "all"
  changed()
end

----------------------------------------------------------------------
-- Slots. `target` is a rule, or "base:<spec>" for a spec's normal set
-- ("base" alone = the active spec's).
----------------------------------------------------------------------
-- Targets: a rule, "base:<spec>" for a spec's set, "outfit:<id>" for an outfit.
function R.setGroup(target)
  if type(target) ~= "string" then return nil end
  return tonumber(target:match("^base:(%d+)$")) or IS.Specs.active()
end

function R.outfitId(key)
  return type(key) == "string" and tonumber(key:match("^outfit:(%d+)$")) or nil
end

function R.outfits()
  IS.char.outfits = IS.char.outfits or {}
  return IS.char.outfits
end

function R.getOutfit(id)
  for i, o in ipairs(R.outfits()) do
    if o.id == id then return o, i end
  end
end

-- The table behind a target (rule, spec set or outfit), or nil.
function R.objOf(target)
  if type(target) ~= "string" then return target end
  local oid = R.outfitId(target)
  if oid then return (R.getOutfit(oid)) end
  return IS:Set(R.setGroup(target))
end

function R.slotsOf(rule)
  if type(rule) == "string" then
    local o = R.objOf(rule)
    return o and o.slots or {}
  end
  return rule.slots
end

-- What a rule wears: its outfit's slots, with its own slots on top.
function R.ruleSlots(rule)
  local o = rule.outfit and R.getOutfit(rule.outfit)
  if not o then return rule.slots end
  local out = {}
  for inv, ref in pairs(o.slots) do out[inv] = ref end
  for inv, ref in pairs(rule.slots) do out[inv] = ref end
  return out
end

local function notify(target)
  if type(target) == "string" and not R.outfitId(target) then IS:Fire("BASE") else changed() end
end

----------------------------------------------------------------------
-- Outfits: named gear sets, worn by a rule or put on by hand
----------------------------------------------------------------------
function R.newOutfit(name)
  local c = IS.char
  c.nextOutfitId = c.nextOutfitId or 1
  local id = c.nextOutfitId
  c.nextOutfitId = id + 1
  local o = { id = id, name = name or ("Outfit " .. id), slots = {} }
  table.insert(R.outfits(), o)
  changed()
  return o
end

function R.deleteOutfit(id)
  local _, i = R.getOutfit(id)
  if not i then return end
  table.remove(R.outfits(), i)
  for _, r in ipairs(IS.char.rules) do
    if r.outfit == id then r.outfit = nil end
  end
  if IS.char.wearing == id then IS.char.wearing = nil end
  changed()
end

function R.renameOutfit(o, name)
  name = tostring(name or ""):gsub("^%s+", ""):gsub("%s+$", "")
  if name == "" or not o then return end
  o.name = name
  changed()
end

function R.setRuleOutfit(rule, id)
  rule.outfit = id and R.getOutfit(id) and id or nil
  changed()
end

-- Put an outfit on by hand (it wins over every rule), or nil to take it off.
function R.wear(id)
  IS.char.wearing = id and R.getOutfit(id) and id or nil
  changed()
end

----------------------------------------------------------------------
-- Icons: chosen, or the first item's icon
----------------------------------------------------------------------
function R.setIcon(target, icon)
  local o = R.objOf(target)
  if not o then return end
  o.icon = icon
  notify(target)
end

function R.iconOf(target)
  local o = R.objOf(target)
  if not o then return nil end
  if o.icon then return o.icon end
  local slots = type(target) == "table" and R.ruleSlots(target) or o.slots or {}
  for _, s in ipairs(IS.Slots.LIST) do
    local ref = slots[s.id]
    if ref and not ref.empty then
      local icon = IS.Items.icon(ref.link or ref.id)
      if icon then return icon end
    end
  end
end

function R.renameSet(group, name)
  name = tostring(name or ""):gsub("^%s+", ""):gsub("%s+$", "")
  if name == "" then return end
  local set = IS:Set(group)
  set.name, set.custom = name, true
  IS:Fire("BASE")
end

-- Back to the spec's own name (EllesmereUI's label or the leading tree).
function R.resetSetName(group)
  local set = IS:Set(group)
  set.custom = nil
  IS:Fire("BASE")
end

-- Put an item (link or id) in a slot. Refuses items that don't fit the slot.
function R.setSlot(rule, inv, item)
  local slots = R.slotsOf(rule)
  if item == nil then
    slots[inv] = nil
  elseif item == "empty" then
    slots[inv] = { empty = true }
  else
    local loc = IS.Items.equipLoc(item)
    if loc and not IS.Slots.fits(loc, inv) then
      return false, "that item doesn't go in " .. IS.Slots.name(inv)
    end
    slots[inv] = IS.Items.ref(item)
  end
  notify(rule)
  return true
end

-- Fill every slot from what's worn now (empty slots included).
function R.captureWorn(rule)
  local slots = R.slotsOf(rule)
  for _, s in ipairs(IS.Slots.LIST) do
    slots[s.id] = IS.Items.ref(IS.Items.invLink(s.id))
  end
  notify(rule)
end

-- Birthday Suit: take off everything that can lose durability (armor, cloak,
-- weapons), so deaths and fights cost no repairs. Neck, rings, trinkets, shirt
-- and tabard never lose durability and stay as they are. A worn item without
-- durability (a druid's idol, a relic) keeps its slot too.
R.DURABLE = { 1, 3, 5, 6, 7, 8, 9, 10, 15, 16, 17, 18 }

-- The slots Birthday Suit empties, judged by what you wear now: { [inv] = true }
function R.nakedSlots()
  local out = {}
  for _, inv in ipairs(R.DURABLE) do
    local worn = GetInventoryItemLink and GetInventoryItemLink("player", inv)
    local max
    if worn and GetInventoryItemDurability then max = select(2, GetInventoryItemDurability(inv)) end
    if not (worn and GetInventoryItemDurability and not max) then out[inv] = true end
  end
  return out
end

-- On: everything that can lose durability comes off and stays off, over every
-- rule. Off: your sets and rules put it all back.
function R.setNaked(on)
  IS.char.naked = on and R.nakedSlots() or nil
  changed()
end

function R.isNaked() return IS.char and IS.char.naked ~= nil end

function R.clearSlots(rule)
  local slots = R.slotsOf(rule)
  for k in pairs(slots) do slots[k] = nil end
  notify(rule)
end

----------------------------------------------------------------------
-- Conditions
----------------------------------------------------------------------
function R.addCondition(rule, typeId)
  local c = IS.Conditions.newCondition(typeId)
  if not c then return end
  rule.conditions[#rule.conditions + 1] = c
  changed()
  return c
end

function R.removeCondition(rule, index)
  table.remove(rule.conditions, index)
  changed()
end

function R.setCondition(rule, index, value)
  local c = rule.conditions[index]
  if not c then return end
  c.value = value
  changed()
end

function R.toggleNegate(rule, index)
  local c = rule.conditions[index]
  if not c then return end
  c.negate = not c.negate
  changed()
end
