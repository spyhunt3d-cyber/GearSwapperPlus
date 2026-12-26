-- Mobs.lua: which creature types live in each dungeon and raid.
--
-- Three sources, like biomes:
--   1. a built-in table of the main types in the original instances (best guess,
--      written by hand: no site publishes creature types per instance for Forever);
--   2. types seen on enemy nameplates while you're inside (learned, account-wide,
--      GearSwapperPlusDB.mobsLearned); a type counts once LEARN_MIN different mobs
--      of it were seen;
--   3. your own fix for an instance (GearSwapperPlusDB.mobs), which replaces both.
-- Fixes and learned types go into the Send Fixes window so the built-in table
-- can be updated.
local _, IS = ...
IS = IS or {}

local M = {}
IS.Mobs = M

M.TYPES = { "Undead", "Demon", "Beast", "Dragonkin", "Elemental", "Giant", "Humanoid", "Mechanical" }
M.LEARN_MIN = 3

local BUILTIN = {
  -- dungeons
  ["Ragefire Chasm"] = { "Humanoid", "Demon", "Beast" },
  ["Wailing Caverns"] = { "Humanoid", "Beast" },
  ["The Deadmines"] = { "Humanoid", "Mechanical" },
  ["Shadowfang Keep"] = { "Undead", "Humanoid" },
  ["Blackfathom Deeps"] = { "Humanoid", "Beast" },
  ["The Stockade"] = { "Humanoid" },
  ["Stormwind Stockade"] = { "Humanoid" },   -- the instance's own name
  ["Gnomeregan"] = { "Mechanical", "Humanoid" },
  ["Razorfen Kraul"] = { "Humanoid", "Beast" },
  ["Scarlet Monastery"] = { "Humanoid", "Undead" },
  ["Razorfen Downs"] = { "Undead", "Humanoid" },
  ["Uldaman"] = { "Humanoid", "Elemental" },
  ["Zul'Farrak"] = { "Humanoid", "Undead" },
  ["Maraudon"] = { "Elemental", "Humanoid", "Beast" },
  ["Sunken Temple"] = { "Humanoid", "Dragonkin" },
  ["The Temple of Atal'Hakkar"] = { "Humanoid", "Dragonkin" },
  ["Blackrock Depths"] = { "Humanoid", "Elemental" },
  ["Blackrock Spire"] = { "Humanoid", "Dragonkin", "Beast" },
  ["Lower Blackrock Spire"] = { "Humanoid", "Beast" },
  ["Upper Blackrock Spire"] = { "Humanoid", "Dragonkin" },
  ["Dire Maul"] = { "Humanoid", "Demon", "Undead" },
  ["Scholomance"] = { "Undead", "Humanoid" },
  ["Stratholme"] = { "Undead", "Humanoid" },
  -- raids
  ["Molten Core"] = { "Elemental", "Giant" },
  ["Onyxia's Lair"] = { "Dragonkin" },
  ["Blackwing Lair"] = { "Dragonkin", "Humanoid" },
  ["Zul'Gurub"] = { "Humanoid", "Beast" },
  ["Ruins of Ahn'Qiraj"] = { "Humanoid", "Beast" },
  ["Ahn'Qiraj Temple"] = { "Humanoid", "Beast" },
  ["Temple of Ahn'Qiraj"] = { "Humanoid", "Beast" },
  ["Naxxramas"] = { "Undead" },
}

local function norm(s) return IS.Biomes.norm(s) end

local BUILTIN_IDX = {}
for name, list in pairs(BUILTIN) do BUILTIN_IDX[norm(name)] = list end

local function db(field)
  if not IS.db then return {} end
  IS.db[field] = IS.db[field] or {}
  return IS.db[field]
end

local function inInstance(ctx)
  return ctx and ctx.instanceType ~= "none" and ctx.instanceType ~= nil and ctx.instanceName ~= nil
end

function M.key(ctx) return "i:" .. norm(ctx.instanceName) end

local function toSet(list)
  local s = {}
  for _, t in ipairs(list or {}) do s[t:lower()] = true end
  return s
end

-- in M.TYPES order, as display names
local function ordered(set)
  local out = {}
  for _, t in ipairs(M.TYPES) do if set[t:lower()] then out[#out + 1] = t end end
  return out
end
M.ordered = ordered

function M.builtin(ctx)
  if not inInstance(ctx) then return {} end
  return toSet(BUILTIN_IDX[norm(ctx.instanceName)])
end

-- learned types as a set (only those seen often enough), and the raw counts
function M.learned(ctx)
  if not inInstance(ctx) then return {}, {} end
  local e = db("mobsLearned")[M.key(ctx)]
  local set = {}
  for t, n in pairs(e and e.types or {}) do
    if n >= M.LEARN_MIN then set[t:lower()] = true end
  end
  return set, e and e.types or {}
end

-- Creature types in the instance you're in, as a set { undead = true }, and where from.
function M.current(ctx)
  if not inInstance(ctx) then return {}, "not in an instance" end
  local o = db("mobs")[M.key(ctx)]
  if o then return toSet(o), "set by you" end
  local set, source = M.builtin(ctx), nil
  if next(set) then source = "built-in" end
  for t in pairs((M.learned(ctx))) do
    if not set[t] then set[t] = true source = source and "built-in + seen here" or "seen here" end
  end
  return set, source or "unknown"
end

function M.fingerprint(ctx)
  return table.concat(ordered((M.current(ctx))), ",")
end

function M.hasOverride(ctx) return inInstance(ctx) and db("mobs")[M.key(ctx)] ~= nil end

-- Fix: op add | remove | reset
function M.edit(ctx, op, t)
  if not inInstance(ctx) then return end
  local o = db("mobs")
  local key = M.key(ctx)
  if op == "reset" then
    o[key] = nil
  else
    local cur = o[key] and toSet(o[key]) or (M.current(ctx))
    if op == "add" then cur[t:lower()] = true end
    if op == "remove" then cur[t:lower()] = nil end
    o[key] = ordered(cur)
    local e = db("mobsLearned")[key] or {}
    e.name, e.id = ctx.instanceName, ctx.instanceID
    db("mobsLearned")[key] = e
  end
  IS:Fire("RULES")
end

----------------------------------------------------------------------
-- Learning from nameplates (Conditions.scanNearby calls M.observe)
----------------------------------------------------------------------
M.seenGuid = {}
M.rev = 0        -- goes up when a type has been seen often enough to count

function M.observe(unit, ctype)
  if not GetInstanceInfo then return end
  local name, itype, _, _, _, _, _, iid = GetInstanceInfo()
  if not name or (itype ~= "party" and itype ~= "raid") then return end
  local guid = UnitGUID and UnitGUID(unit)
  if not guid or (issecretvalue and issecretvalue(guid)) then return end
  if M.seenGuid[guid] then return end
  M.seenGuid[guid] = true
  -- display name in M.TYPES spelling
  local disp
  for _, t in ipairs(M.TYPES) do if t:lower() == ctype then disp = t end end
  if not disp then return end
  local learned = db("mobsLearned")
  local key = "i:" .. norm(name)
  local e = learned[key] or { types = {} }
  e.name, e.id = name, iid
  e.types = e.types or {}
  e.types[disp] = (e.types[disp] or 0) + 1
  if e.types[disp] == M.LEARN_MIN then M.rev = M.rev + 1 end
  learned[key] = e
end

----------------------------------------------------------------------
-- Report lines for the Send Fixes window
----------------------------------------------------------------------
local function same(a, b) return table.concat(a, ",") == table.concat(b, ",") end

-- One entry { key, line } per instance where you fixed the types, or where
-- types were seen that the built-in table doesn't have.
local function collect()
  local out = {}
  local learned, fixes = db("mobsLearned"), db("mobs")
  local keys = {}
  for k in pairs(learned) do keys[#keys + 1] = k end
  for k in pairs(fixes) do if not learned[k] then keys[#keys + 1] = k end end
  table.sort(keys)
  for _, key in ipairs(keys) do
    local e = learned[key] or {}
    local name = e.name or key:sub(3)
    local builtin = ordered(toSet(BUILTIN_IDX[key:sub(3)]))
    local inB = toSet(builtin)
    local seenText, newSeen = {}, false
    for _, t in ipairs(M.TYPES) do
      local n = e.types and e.types[t]
      if n then
        seenText[#seenText + 1] = t .. " " .. n
        if n >= M.LEARN_MIN and not inB[t:lower()] then newSeen = true end
      end
    end
    local fix = fixes[key]
    if (fix and not same(fix, builtin)) or newSeen then
      local line = name .. (e.id and (" [instance " .. e.id .. "]") or "") .. " mobs: built-in "
        .. (#builtin > 0 and table.concat(builtin, ", ") or "none")
      if #seenText > 0 then line = line .. "; seen " .. table.concat(seenText, ", ") end
      if fix then line = line .. "; should be " .. (#fix > 0 and table.concat(fix, ", ") or "none") end
      out[#out + 1] = { key = key, line = line }
    end
  end
  return out
end

-- Lines not yet sent (all = every line).
function M.reportLines(all)
  local sent, out = db("mobsSent"), {}
  for _, e in ipairs(collect()) do
    if all or sent[e.key] ~= e.line then out[#out + 1] = e.line end
  end
  return out
end

-- Clear Log: remember what was sent, so only new findings show next time.
-- Learned types stay: rules still use them.
function M.clearReports()
  local sent = db("mobsSent")
  for _, e in ipairs(collect()) do sent[e.key] = e.line end
end
