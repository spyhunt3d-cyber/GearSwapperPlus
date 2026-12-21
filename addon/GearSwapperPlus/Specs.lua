-- Specs.lua: talent specs (dual spec) and the normal gear set for each one.
-- Every spec has its own set: IS.char.sets[group] = { name, slots, init }.
-- Switching spec puts on that spec's set; rules still go on top of it.
-- Without dual spec there is one spec, and the main tree can still be checked.
local _, IS = ...
IS = IS or {}

local SP = {}
IS.Specs = SP

-- A plain number from a game call, or nil (the client may hand back "secret"
-- values that can't be used outside secure code).
local function plain(fn, ...)
  if not fn then return nil end
  local ok, v = pcall(fn, ...)
  if not ok or type(v) ~= "number" then return nil end
  if issecretvalue and issecretvalue(v) then return nil end
  return v
end

-- WoW Forever: C_SpecializationInfo.GetActiveSpecGroup / GetNumSpecGroups
-- (what EllesmereUI uses). Classic dual spec: GetActiveTalentGroup.
function SP.active()
  local SI = C_SpecializationInfo
  return plain(SI and SI.GetActiveSpecGroup)
      or plain(GetActiveTalentGroup, false, false)
      or 1
end

function SP.count()
  local n = plain(GetNumSpecGroups) or plain(GetNumTalentGroups, false, false) or 1
  return math.max(1, n, SP.active())
end

----------------------------------------------------------------------
-- EllesmereUI: its own spec names (Data Bars "Dual Spec" block, primaryLabel /
-- secondaryLabel) and its reading of each group's talent trees.
----------------------------------------------------------------------
local LABEL_KEYS = { "primaryLabel", "secondaryLabel" }

function SP.euiLabel(group)
  local key = LABEL_KEYS[group]
  local E = _G.EllesmereUI
  if not key or not (E and E.Lite and E.Lite.GetAddon) then return nil end
  local ok, a = pcall(E.Lite.GetAddon, "EllesmereUIDataBars", true)
  local bars = ok and a and a.db and a.db.profile and a.db.profile.bars
  if type(bars) ~= "table" then return nil end
  for _, bar in pairs(bars) do
    for _, block in ipairs(type(bar) == "table" and bar.blocks or {}) do
      if block.type == "dualspec" then
        local v = block.settings and block.settings[key]
        if type(v) == "string" and v ~= "" then return v end
      end
    end
  end
end

-- { trees = { { name, spent } }, lead = index } from EllesmereUI, if loaded.
local function euiBuild(group)
  local E = _G.EllesmereUI
  local fn = E and E.ForeverSpecGroupTalents
  if not fn then return nil end
  local ok, d = pcall(fn, group)
  if ok and type(d) == "table" and type(d.trees) == "table" then return d end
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
  local d = euiBuild(group)
  if d and d.lead and d.trees[d.lead] and d.trees[d.lead].name then
    local t = d.trees[d.lead]
    return t.name, tonumber(t.spent) or 0
  end
  local best
  for _, t in ipairs(SP.trees(group)) do
    if t.points > 0 and (not best or t.points > best.points) then best = t end
  end
  return best and best.name, best and best.points
end

-- The spec's own name: EllesmereUI's label, else its leading tree, else nil.
function SP.name(group)
  return SP.euiLabel(group) or (SP.mainTree(group))
end

-- "Spec 2: Bear", "Spec 2 (Protection 31)", or "Spec 2".
function SP.label(group)
  local eui = SP.euiLabel(group)
  if eui then return string.format("Spec %d: %s", group, eui) end
  local tree, points = SP.mainTree(group)
  if tree then return string.format("Spec %d (%s %d)", group, tree, points) end
  return "Spec " .. group
end

----------------------------------------------------------------------
-- Gear sets per spec
----------------------------------------------------------------------
-- A set is named after its spec (EllesmereUI's label, else the leading tree)
-- until the player renames it in GearSwapper+ (custom = true).
function IS:Set(group)
  group = group or SP.active()
  local sets = self.char.sets
  if not sets[group] then
    sets[group] = { name = group == 1 and "Normal Gear" or ("Spec " .. group .. " Gear"), slots = {}, init = false }
  end
  local set = sets[group]
  -- old default names, now in Title Case
  if set.name == "Normal gear" then set.name = "Normal Gear" end
  if set.name == "Spec " .. group .. " gear" then set.name = "Spec " .. group .. " Gear" end
  if not set.custom then
    local n = SP.name(group)
    if n then set.name = n end
  end
  return set
end

-- Slots of the set worn now (the active spec's).
function IS:BaseSlots()
  return self:Set(SP.active()).slots
end
