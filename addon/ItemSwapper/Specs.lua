-- Specs.lua: talent specs (dual spec) and the normal gear set for each one.
-- Every spec has its own set: IS.char.sets[group] = { name, slots, init }.
-- Switching spec puts on that spec's set; rules still go on top of it.
-- Without dual spec there is one spec, and the main tree can still be checked.
local _, IS = ...
IS = IS or {}

local SP = {}
IS.Specs = SP

function SP.active()
  local g = GetActiveTalentGroup and GetActiveTalentGroup(false, false)
  return tonumber(g) or 1
end

function SP.count()
  local n = GetNumTalentGroups and GetNumTalentGroups(false, false)
  n = tonumber(n) or 1
  return math.max(1, n, SP.active())
end

-- Name and points of one talent tree. Classic returns name, icon, points;
-- later clients return id, name, description, icon, points.
local function tabInfo(tab, group)
  if not GetTalentTabInfo then return end
  local r = { pcall(GetTalentTabInfo, tab, false, false, group) }
  if not r[1] then return end
  if type(r[2]) == "number" then return r[3], tonumber(r[6]) or 0 end
  return r[2], tonumber(r[4]) or 0
end

function SP.trees(group)
  local out = {}
  local n = GetNumTalentTabs and GetNumTalentTabs() or 0
  for tab = 1, n do
    local name, points = tabInfo(tab, group)
    if name then out[#out + 1] = { name = name, points = points } end
  end
  return out
end

-- The tree with the most points in a spec (nil with no points spent).
function SP.mainTree(group)
  local best
  for _, t in ipairs(SP.trees(group)) do
    if t.points > 0 and (not best or t.points > best.points) then best = t end
  end
  return best and best.name, best and best.points
end

-- "Spec 2 (Protection 31)"
function SP.label(group)
  local tree, points = SP.mainTree(group)
  if tree then return string.format("Spec %d (%s %d)", group, tree, points) end
  return "Spec " .. group
end

----------------------------------------------------------------------
-- Gear sets per spec
----------------------------------------------------------------------
function IS:Set(group)
  group = group or SP.active()
  local sets = self.char.sets
  if not sets[group] then
    sets[group] = { name = group == 1 and "Normal gear" or ("Spec " .. group .. " gear"), slots = {}, init = false }
  end
  return sets[group]
end

-- Slots of the set worn now (the active spec's).
function IS:BaseSlots()
  return self:Set(SP.active()).slots
end
