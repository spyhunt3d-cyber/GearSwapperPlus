-- Biomes.lua: WoW Forever biomes (terrain types that boost some gear).
--
-- No documented client API says which biome you're in, so this works from a
-- table of zones, subzones and instances -> biomes (community data from
-- wowforever.be, as known on 3 Dec 2026; new raids and their rooms from
-- forever-codex.com, 21 Dec 2026). A zone can hold several biomes.
-- Where the table is wrong, or a zone mixes biomes by area, the player can set
-- the biomes of the current area by hand (/gsw biome add|remove|clear); that
-- override wins over the table. /gsw biomeapi lists any biome API the client has.
local _, IS = ...
IS = IS or {}

local B = {}
IS.Biomes = B

B.LIST = {
  { id = "forest",   name = "Forest and Grassland" },
  { id = "marsh",    name = "Marsh and Swamp" },
  { id = "waste",    name = "Wasteland" },
  { id = "desert",   name = "Desert" },
  { id = "snowy",    name = "Snowy" },
  { id = "mountain", name = "Mountainous" },
  { id = "haunted",  name = "Haunted" },
  { id = "cave",     name = "Cavernous or Underground" },
  { id = "city",     name = "Stronghold or City" },
  { id = "volcanic", name = "Volcanic" },
}
B.byId = {}
for _, b in ipairs(B.LIST) do B.byId[b.id] = b end

function B.name(id)
  local b = B.byId[id]
  return b and b.name or tostring(id)
end

-- Names compare without case, punctuation or a leading "The".
function B.norm(s)
  s = tostring(s or ""):lower():gsub("^the%s+", "")
  return (s:gsub("[^%w]", ""))
end

local function set(list)
  local out = {}
  for _, k in ipairs(list) do out[k] = true end
  return out
end

-- Zones (the name GetRealZoneText gives) -> biomes.
local ZONES = {
  ["Alterac Mountains"] = { "snowy", "mountain" },
  ["Arathi Highlands"] = { "forest", "mountain" },
  ["Ashenvale"] = { "forest" },
  ["Azshara"] = { "forest", "mountain" },
  ["Badlands"] = { "waste", "desert", "mountain" },
  ["Blackrock Mountain"] = { "mountain", "city" },
  ["Blasted Lands"] = { "waste", "desert" },
  ["Booty Bay"] = { "forest", "city" },
  ["Burning Steppes"] = { "waste", "mountain" },
  ["Darkshore"] = { "forest", "marsh" },
  ["Darnassus"] = { "forest", "city" },
  ["Deadwind Pass"] = { "waste", "mountain", "haunted" },
  ["Desolace"] = { "waste", "desert" },
  ["Dun Morogh"] = { "forest", "snowy", "mountain" },
  ["Durotar"] = { "waste", "desert" },
  ["Duskwood"] = { "forest", "haunted" },
  ["Dustwallow Marsh"] = { "forest", "marsh" },
  ["Eastern Plaguelands"] = { "forest", "waste", "haunted" },
  ["Elwynn Forest"] = { "forest" },
  ["Everlook"] = { "city" },
  ["Felwood"] = { "forest", "waste", "haunted" },
  ["Feralas"] = { "forest", "marsh" },
  ["Gadgetzan"] = { "city" },
  ["Gates of Ahn'Qiraj"] = { "desert", "city" },
  ["Gilneas"] = { "forest", "haunted", "city" },
  ["Hillsbrad Foothills"] = { "forest", "mountain" },
  ["Ironforge"] = { "cave", "city" },
  ["Loch Modan"] = { "forest", "mountain" },
  ["Moonglade"] = { "forest" },
  ["Mount Hyjal"] = { "forest", "mountain" },
  ["Mulgore"] = { "forest", "mountain" },
  ["Orgrimmar"] = { "waste", "desert", "city" },
  ["Redridge Mountains"] = { "forest", "mountain" },
  ["Riverglades"] = { "forest", "marsh" },
  ["Ruins of Gilneas"] = { "forest", "haunted", "city" },
  ["Searing Gorge"] = { "waste", "mountain" },
  ["Shen'dralas"] = { "forest", "waste", "haunted" },
  ["Silithus"] = { "waste", "desert" },
  ["Silverpine Forest"] = { "forest", "waste", "haunted" },
  ["Stonetalon Mountains"] = { "forest", "mountain" },
  ["Stormwind City"] = { "forest", "city" },
  ["Stranglethorn Vale"] = { "forest", "mountain" },
  ["Swamp of Sorrows"] = { "forest", "marsh", "haunted" },
  ["Tanaris"] = { "waste", "desert" },
  ["Teldrassil"] = { "forest" },
  ["Thalanaar"] = { "forest" },
  ["The Barrens"] = { "waste", "desert", "mountain" },
  ["The Hinterlands"] = { "forest", "mountain" },
  ["Thousand Needles"] = { "desert", "mountain" },
  ["Thunder Bluff"] = { "mountain", "city" },
  ["Tirisfal Glades"] = { "forest", "waste", "haunted" },
  ["Undercity"] = { "waste", "haunted", "cave", "city" },
  ["Un'Goro Crater"] = { "forest", "marsh" },
  ["Western Plaguelands"] = { "forest", "waste", "haunted" },
  ["Westfall"] = { "forest", "waste" },
  ["Wetlands"] = { "forest", "marsh" },
  ["Winterspring"] = { "forest", "snowy", "mountain" },
  ["Zephras Isle"] = { "forest", "mountain" },
}

-- Subzones that are their own biome, whatever the zone says.
local SUBZONES = {
  ["Manor Mistmantle"] = { "haunted" },   -- forever-codex.com; may be an instance instead
  ["Booty Bay"] = { "forest", "city" },
  ["Gadgetzan"] = { "city" },
  ["Everlook"] = { "city" },
  ["Thalanaar"] = { "forest" },
}

-- Instances (name GetInstanceInfo gives) -> biomes.
local INSTANCES = {
  ["Alcaz Prison"] = { "cave", "city" },
  ["Blackfathom Deeps"] = { "city" },
  ["Blackmaw Hold"] = { "forest", "mountain", "cave", "city" },
  ["Blackrock Depths"] = { "cave", "city" },
  ["Blackrock Spire"] = { "cave", "city" },
  ["Blackwing Lair"] = { "cave", "city" },
  ["City of Dalaran"] = { "city" },
  ["The Deadmines"] = { "cave", "city" },
  ["Dire Maul"] = { "forest", "haunted", "city" },
  ["The Drowned City"] = { "marsh", "haunted", "city" },
  ["Excavation Site"] = { "forest", "marsh" },
  ["Gnomeregan"] = { "cave", "city" },
  ["The Hall of Thanes"] = { "haunted", "cave", "city" },
  ["Krol'dok Stronghold"] = { "forest", "mountain", "city" },
  ["Maraudon"] = { "marsh", "haunted", "cave" },
  ["Molten Core"] = { "cave" },
  ["Onyxia's Lair"] = { "cave" },
  ["Ragefire Chasm"] = { "cave" },
  ["Razorfen Downs"] = { "waste", "haunted", "city" },
  ["Razorfen Kraul"] = { "waste", "city" },
  ["Ruins of Lordaeron"] = { "waste", "haunted", "city" },
  ["Scarlet Monastery"] = { "haunted", "city" },
  ["Scholomance"] = { "haunted", "city" },
  ["Shadowfang Keep"] = { "forest", "haunted", "city" },
  ["The Shaper's Terrace"] = { "forest", "marsh" },
  ["The Stockade"] = { "cave", "city" },
  ["Stratholme"] = { "waste", "haunted", "city" },
  ["Sunken Temple"] = { "marsh", "haunted", "city" },
  ["The Temple of Atal'Hakkar"] = { "marsh", "haunted", "city" },
  ["Uldaman"] = { "desert", "cave", "city" },
  ["Wailing Caverns"] = { "marsh", "cave" },
  ["Zul'Farrak"] = { "waste", "desert", "haunted", "city" },
  ["Zul'Gurub"] = { "forest", "haunted", "city" },
  ["Naxxramas"] = { "haunted", "city" },
  ["Ruins of Ahn'Qiraj"] = { "desert", "city" },
  ["Temple of Ahn'Qiraj"] = { "desert", "city" },
  ["Alterac Valley"] = { "forest", "snowy", "mountain" },
  ["Arathi Basin"] = { "forest", "mountain" },
  ["Warsong Gulch"] = { "forest", "city" },
  ["Darkspear Islands"] = { "forest" },
  -- From forever-codex.com/gear/biomes (client build 1.60.2.71567), Dec 21 2026:
  ["Hyjal Summit"] = { "forest", "mountain" },
  ["The Barrow Deeps"] = { "haunted", "cave" },
  ["Archimonde's Fall"] = { "forest", "mountain" },
  ["Manor Mistmantle"] = { "haunted" },
}

-- Named rooms inside instances (forever-codex.com, same build). Inside an
-- instance, a listed room's biomes replace the instance's own.
local ROOMS = {
  -- Hyjal Summit
  ["Southern Peaks"] = { "snowy" },
  ["The Undergrove"] = { "marsh", "haunted", "cave" },
  ["Verdant Labyrinth"] = { "haunted" },
  -- The Barrow Deeps
  ["Blackmaw Den"] = { "forest", "marsh" },
  ["Fungi Forest"] = { "forest", "marsh" },
  ["Lair of the Seer"] = { "forest", "marsh" },
  ["Lucent Grotto"] = { "snowy", "cave" },
  ["Seat of the Raven"] = { "snowy", "cave" },
  ["Shimmering Cavern"] = { "snowy", "cave" },
  ["Silken Hollow"] = { "marsh" },
  ["Vault of Chains"] = { "waste", "cave" },
  ["Vor'danar Prison"] = { "waste", "cave" },
}

local function index(t)
  local out = {}
  for name, list in pairs(t) do out[B.norm(name)] = list end
  return out
end
local ZONE_IDX, SUB_IDX, INST_IDX, ROOM_IDX = index(ZONES), index(SUBZONES), index(INSTANCES), index(ROOMS)

----------------------------------------------------------------------
-- Overrides set in game (account-wide): GearSwapperPlusDB.biomes["zone|subzone"] = { ids }
----------------------------------------------------------------------
local function overrides()
  if not IS.db then return {} end
  IS.db.biomes = IS.db.biomes or {}
  return IS.db.biomes
end

-- The area an override is stored under: the instance, or zone + subzone.
function B.areaKey(ctx)
  if ctx.instanceType ~= "none" and ctx.instanceName then
    return "i:" .. B.norm(ctx.instanceName)
  end
  return B.norm(ctx.zone) .. "|" .. B.norm(ctx.subzone)
end

function B.areaName(ctx)
  if ctx.instanceType ~= "none" and ctx.instanceName then return ctx.instanceName end
  if ctx.subzone and ctx.subzone ~= "" then return ctx.zone .. " / " .. ctx.subzone end
  return ctx.zone
end

-- Biomes here, as a set { id = true }, and where the answer came from.
function B.current(ctx)
  local o = overrides()
  local key = B.areaKey(ctx)
  if o[key] then return set(o[key]), "set by you" end
  if ctx.instanceType ~= "none" and ctx.instanceName then
    local room = ctx.subzone and ctx.subzone ~= "" and ROOM_IDX[B.norm(ctx.subzone)]
    if room then return set(room), "room table" end
    local list = INST_IDX[B.norm(ctx.instanceName)]
    if list then return set(list), "instance table" end
    return {}, "unknown instance"
  end
  -- a zone-wide override (set with no subzone) covers the whole zone
  local zkey = B.norm(ctx.zone) .. "|"
  if o[zkey] then return set(o[zkey]), "set by you (zone)" end
  local list = SUB_IDX[B.norm(ctx.subzone)] or ZONE_IDX[B.norm(ctx.zone)]
  if list then return set(list), "zone table" end
  return {}, "unknown zone"
end

function B.fingerprint(ctx)
  local cur = B.current(ctx)
  local ids = {}
  for _, b in ipairs(B.LIST) do
    if cur[b.id] then ids[#ids + 1] = b.id end
  end
  return table.concat(ids, ",")
end

-- Is there an override for this area (or, zoneWide, for the whole zone)?
function B.hasOverride(ctx, zoneWide)
  local key = B.areaKey(ctx)
  if zoneWide and ctx.instanceType == "none" then key = B.norm(ctx.zone) .. "|" end
  return overrides()[key] ~= nil
end

-- Find a biome id from what the player typed ("forest", "swamp", "city"...).
function B.match(text)
  local t = B.norm(text)
  if t == "" then return nil end
  for _, b in ipairs(B.LIST) do
    if b.id == t or B.norm(b.name):find(t, 1, true) then return b.id end
  end
end

-- Change the biomes of the current area. op: add | remove | clear | reset
-- (reset drops the override and goes back to the table). zoneWide: whole zone.
function B.edit(ctx, op, id, zoneWide)
  local o = overrides()
  local key = B.areaKey(ctx)
  if zoneWide and ctx.instanceType == "none" then key = B.norm(ctx.zone) .. "|" end
  if op == "reset" then
    o[key] = nil
  else
    local cur = o[key] and set(o[key]) or B.current(ctx)
    if op == "clear" then cur = {} end
    if op == "add" and id then cur[id] = true end
    if op == "remove" and id then cur[id] = nil end
    local list = {}
    for _, b in ipairs(B.LIST) do
      if cur[b.id] then list[#list + 1] = b.id end
    end
    o[key] = list
  end
  IS:Fire("RULES")
end

-- The player's buffs and debuffs with spell ids (in case the biome is an aura).
function B.auras()
  local out = {}
  for _, filter in ipairs({ "HELPFUL", "HARMFUL" }) do
    for i = 1, 40 do
      local name, spellId
      if C_UnitAuras and C_UnitAuras.GetAuraDataByIndex then
        local a = C_UnitAuras.GetAuraDataByIndex("player", i, filter)
        if a then name, spellId = a.name, a.spellId end
      elseif UnitAura then
        local r = { UnitAura("player", i, filter) }
        name, spellId = r[1], r[10]
      end
      if not name then break end
      out[#out + 1] = name .. " (" .. tostring(spellId) .. ")"
    end
  end
  return out
end

-- Any global or C_* function whose name mentions "biome" (to find a real API).
function B.probe()
  local hits = {}
  for k, v in pairs(_G) do
    if type(k) == "string" then
      if k:lower():find("biome", 1, true) then hits[#hits + 1] = k .. " (" .. type(v) .. ")" end
      if k:sub(1, 2) == "C_" and type(v) == "table" then
        for k2, v2 in pairs(v) do
          if type(k2) == "string" and k2:lower():find("biome", 1, true) then
            hits[#hits + 1] = k .. "." .. k2 .. " (" .. type(v2) .. ")"
          end
        end
      end
    end
  end
  table.sort(hits)
  return hits
end
