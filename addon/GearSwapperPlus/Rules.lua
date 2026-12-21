-- Rules.lua: create, edit and order rules. A rule:
--   { id, name, enabled, match = "all"|"any", conditions = { ... },
--     slots = { [invSlot] = item ref } }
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

function R.setMatch(rule, m)
  rule.match = (m == "any") and "any" or "all"
  changed()
end

----------------------------------------------------------------------
-- Slots. `target` is a rule, or "base:<spec>" for a spec's normal set
-- ("base" alone = the active spec's).
----------------------------------------------------------------------
function R.setGroup(target)
  if type(target) ~= "string" then return nil end
  return tonumber(target:match("^base:(%d+)$")) or IS.Specs.active()
end

function R.slotsOf(rule)
  if type(rule) == "string" then return IS:Set(R.setGroup(rule)).slots end
  return rule.slots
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
  if type(rule) == "string" then IS:Fire("BASE") else changed() end
  return true
end

-- Fill every slot from what's worn now (empty slots included).
function R.captureWorn(rule)
  local slots = R.slotsOf(rule)
  for _, s in ipairs(IS.Slots.LIST) do
    slots[s.id] = IS.Items.ref(IS.Items.invLink(s.id))
  end
  if type(rule) == "string" then IS:Fire("BASE") else changed() end
end

function R.clearSlots(rule)
  local slots = R.slotsOf(rule)
  for k in pairs(slots) do slots[k] = nil end
  if type(rule) == "string" then IS:Fire("BASE") else changed() end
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
