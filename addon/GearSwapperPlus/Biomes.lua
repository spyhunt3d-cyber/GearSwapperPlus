-- Biomes.lua: WoW Forever biomes (terrain types that boost some gear).
--
-- No documented client API says which biome you're in, so this looks the area up
-- in the game's own area lists (BiomeData.lua and B.lookup, from Biomes Forever
-- by tovox). Places those lists don't have fall back to the tables below, by
-- English name (community data from wowforever.be, 3 Dec 2026, and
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
  ["Booty Bay"] = { "forest", "mountain", "city" },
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
  ["Everlook"] = { "forest", "snowy", "mountain", "city" },
  ["Felwood"] = { "forest", "waste", "haunted" },
  ["Feralas"] = { "forest", "marsh" },
  ["Gadgetzan"] = { "waste", "desert", "city" },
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
  ["Thalanaar"] = { "forest", "marsh" },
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
  ["Manor Mistmantle"] = { "forest", "haunted" },   -- the spot in Duskwood; the dungeon is below
  ["Booty Bay"] = { "forest", "mountain", "city" },
  ["Gadgetzan"] = { "waste", "desert", "city" },
  ["Everlook"] = { "forest", "snowy", "mountain", "city" },
  ["Thalanaar"] = { "forest", "marsh" },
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
  ["Excavation Site: Wetlands"] = { "forest", "marsh" },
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
  ["Manor Mistmantle"] = { "haunted", "city" },
}

-- Named rooms inside instances (forever-codex.com, same build). Inside an
-- instance, a listed room's biomes replace the instance's own.
local ROOMS = {
  -- Hyjal Summit
  ["Southern Peaks"] = { "forest", "snowy", "mountain" },
  ["The Undergrove"] = { "forest", "marsh", "mountain", "haunted", "cave" },
  ["Verdant Labyrinth"] = { "forest", "mountain", "haunted" },
  -- The Barrow Deeps
  ["Blackmaw Den"] = { "forest", "marsh", "cave" },
  ["Fungi Forest"] = { "forest", "marsh", "cave" },
  ["Lair of the Seer"] = { "forest", "marsh", "cave" },
  ["Lucent Grotto"] = { "snowy", "cave" },
  ["Seat of the Raven"] = { "snowy", "cave", "city" },
  ["Shimmering Cavern"] = { "snowy", "cave" },
  ["Silken Hollow"] = { "marsh", "cave" },
  ["Vault of Chains"] = { "waste", "cave", "city" },
  ["Vor'danar Prison"] = { "waste", "cave", "city" },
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

----------------------------------------------------------------------
-- Area lookup, adapted from Biomes Forever by tovox (MIT). The game decides a
-- biome by area; addons get the map id and the names of the zone and subzone,
-- so those are matched against the names of that map's areas.
----------------------------------------------------------------------
local areaNames = {}
function B.areaNameOf(id)
  if areaNames[id] then return areaNames[id] end
  if C_Map and C_Map.GetAreaInfo then
    local ok, v = pcall(C_Map.GetAreaInfo, id)
    if ok and not (issecretvalue and issecretvalue(v)) and type(v) == "string" and v ~= "" then
      areaNames[id] = v
      return v
    end
  end
  return IS.BiomeData.NAMES[id]
end

local function clean(s) return (tostring(s or ""):lower():gsub("^%s+", ""):gsub("%s+$", "")) end

-- Does what the player typed name this zone? The full name, or whole words of
-- it: "Plaguelands" is both Western and Eastern Plaguelands.
function B.namesZone(typed, zone)
  typed, zone = clean(typed), clean(zone)
  if typed == "" or zone == "" then return false end
  if typed == zone then return true end
  return #typed >= 4 and (" " .. zone .. " "):find(" " .. typed .. " ", 1, true) ~= nil
end

-- Outside some dungeons the game already gives the dungeon's name as the zone
-- (Caer Darrow is "Scholomance"), while you aren't in the dungeon yet. Such a
-- spot counts as the dungeon and as the outdoor zone around it.
-- { zone area id, English name, instance map id, outdoor zone's area id, subzone }
local ENTRANCES = {
  { 2057, "Scholomance", 289, 28, "Caer Darrow" },
  { 2017, "Stratholme", 329, 139 },
  { 3456, "Naxxramas", 533, 139 },
  { 796, "Scarlet Monastery", 189, 85 },
  { 209, "Shadowfang Keep", 33, 130 },
  { 721, "Gnomeregan", 90, 1 },
  { 1337, "Uldaman", 70, 3 },
  { 1477, "The Temple of Atal'Hakkar", 109, 8 },
  { 1581, "The Deadmines", 36, 40 },
  { 717, "The Stockade", 34, 1519 },
  { 1977, "Zul'Gurub", 309, 33 },
  { 1583, "Blackrock Spire", 229, 25 },
  { 1584, "Blackrock Depths", 230, 25 },
  { 2717, "Molten Core", 409, 25 },
  { 2677, "Blackwing Lair", 469, 25 },
  { 2437, "Ragefire Chasm", 389, 1637 },
  { 718, "Wailing Caverns", 43, 17 },
  { 491, "Razorfen Kraul", 47, 17 },
  { 722, "Razorfen Downs", 129, 17 },
  { 719, "Blackfathom Deeps", 48, 331 },
  { 2100, "Maraudon", 349, 405 },
  { 2557, "Dire Maul", 429, 357 },
  { 1176, "Zul'Farrak", 209, 440 },
  { 2159, "Onyxia's Lair", 249, 15 },
  { 3429, "Ruins of Ahn'Qiraj", 509, 1377 },
  { 3428, "Ahn'Qiraj", 531, 1377 },
  -- new in WoW Forever (outdoor zones from Blizzard's dungeon preview, 20 Oct 2026)
  { 16919, "The Hall of Thanes", 3065, 1 },
  { 16611, "Ruins of Lordaeron", 2999, 85 },
  { 16732, "Excavation Site: Wetlands", 2998, 11 },
  { 16544, "City of Dalaran", 2959, 36 },
  { 16550, "The Drowned City", 2970, 33 },
  { 16842, "Krol'dok Stronghold", 3039, 16591 },
  { 16620, "Alcaz Prison", 2994, 15 },
  { 16554, "Blackmaw Hold", 2974, 16 },
  { 16667, "The Shaper's Terrace", 3001, 490 },
  { 17191, "Manor Mistmantle", 3109, 10 },
  { 16870, "Archimonde's Fall", 3049, 616 },
  { 16871, "The Barrow Deeps", 3052, 616 },
  { 16597, "Hyjal Summit", 2981, 616 },
  -- an outdoor spot with a zone name of its own, not a dungeon's door
  { 3478, "Gates of Ahn'Qiraj", nil, 1377 },
}

-- Outside a dungeon: the outdoor zone's name, the dungeon's map id and name.
function B.entrance(ctx)
  if ctx.instanceType ~= "none" then return nil end
  for _, e in ipairs(ENTRANCES) do
    local parent = e[4] and B.areaNameOf(e[4])
    if ctx.zone == e[2] or (ctx.zone ~= "" and ctx.zone == B.areaNameOf(e[1]))
        or (e[5] and ctx.subzone == e[5] and ctx.zone == parent) then
      return parent, e[3], e[3] and e[2]
    end
  end
end

-- The outdoor zones by continent, for the Zone condition's list, in the
-- client's language. Left out: dungeons and raids the map data counts as zones.
local NOT_ZONES = { [1477] = true, [1583] = true, [1584] = true, [2159] = true }
function B.zoneList()
  local out = {}
  for _, g in ipairs({ { 0, "Eastern Kingdoms" }, { 1, "Kalimdor" }, { 2991, "Elsewhere" } }) do
    local list, seen = {}, {}
    for id in pairs(IS.BiomeData.MAPS[g[1]].zones) do
      local name = not NOT_ZONES[id] and B.areaNameOf(id)
      if name and not seen[name] then seen[name] = true list[#list + 1] = name end
    end
    -- "The Barrens" sorts under B
    local function key(n) return (n:lower():gsub("^the ", "")) end
    table.sort(list, function(a, b) return key(a) < key(b) end)
    out[#out + 1] = { group = g[2], list = list }
  end
  return out
end

-- Does it name a whole outdoor zone (not a subzone or a dungeon)?
function B.isZone(typed)
  for _, map in ipairs({ 0, 1, 2991 }) do
    local m = IS.BiomeData.MAPS[map]
    for id in pairs(m and m.zones or {}) do
      if B.namesZone(typed, B.areaNameOf(id)) then return true end
    end
  end
  return false
end

-- The lowest matching area id, so the result never depends on table order.
local function findByName(list, wanted)
  if not list or type(wanted) ~= "string" or wanted == "" then return nil end
  local best
  for id in pairs(list) do
    if type(id) == "number" and (best == nil or id < best) and B.areaNameOf(id) == wanted then best = id end
  end
  return best
end

-- A part of the zone by its own name, or by an indoor room that belongs to it.
local function findPart(zone, wanted)
  local id = findByName(zone.parts, wanted)
  if id then return id, false end
  id = zone.rooms and zone.rooms[wanted]
  if id and zone.parts and zone.parts[id] then return id, true end
end

-- { zoneID, zoneVia, partID, partVia, list = biome ids, volcanic }, or nil if
-- the game data doesn't have this place.
function B.lookup(ctx)
  local map = IS.BiomeData and ctx.instanceID and IS.BiomeData.MAPS[ctx.instanceID]
  if not map then return nil end
  local r = { list = {} }
  r.zoneID, r.zoneVia = findByName(map.zones, ctx.zone) or findByName(map.zones, ctx.zoneText)
    or findByName(map.zones, ctx.parentZone), "by name"
  if not r.zoneID then r.zoneID, r.zoneVia = map.default, "map default" end
  local zone = r.zoneID and map.zones[r.zoneID]
  if not zone then return nil end
  local found = zone
  if zone.parts then
    local id, isRoom, via
    local sub, mini = ctx.subzone or "", ctx.minimap or ""
    if sub ~= "" then
      id, isRoom = findPart(zone, sub)
      via = "by subzone"
    elseif mini ~= "" and mini ~= ctx.zone and mini ~= ctx.zoneText and mini ~= B.areaNameOf(r.zoneID) then
      -- with no subzone the minimap shows the zone's name; anything else is a part
      id, isRoom = findPart(zone, mini)
      via = "by minimap text"
    end
    if not id and r.zoneVia == "map default" and sub == "" then
      -- a raid part can fill the zone text itself (The Undergrove in Hyjal Summit)
      id = findByName(zone.parts, ctx.zone) or findByName(zone.parts, ctx.zoneText)
      isRoom, via = false, "by zone text"
    end
    if id then
      r.partID, r.partVia = id, isRoom and "by room name" or via
      found = zone.parts[id]
    end
  end
  for _, id in ipairs(found) do
    -- the Volcanic list isn't confirmed (no item uses it): only /gsw biome check shows it
    if id == "volcanic" then r.volcanic = true else r.list[#r.list + 1] = id end
  end
  return r
end

-- Everything behind the result, to report a wrong one (/gsw biome check).
function B.check()
  local ctx = IS.Conditions.context()
  local function q(v) return '"' .. tostring(v or "") .. '"' end
  local function area(id, via)
    return id and string.format("%d %s (%s)", id, B.areaNameOf(id) or "?", via or "?") or "none"
  end
  local version, build
  if GetBuildInfo then version, build = GetBuildInfo() end
  local client = tostring(version) .. "." .. tostring(build)
  IS:Print("biome check. Client " .. client .. ", biome data " .. IS.BiomeData.BUILD
    .. (client ~= IS.BiomeData.BUILD and " (another build: new or changed areas may be missing)." or "."))
  IS:Print("map " .. tostring(ctx.instanceID) .. ", instance " .. q(ctx.instanceName) .. ", type " .. tostring(ctx.instanceType))
  IS:Print("zone " .. q(ctx.zone) .. ", zone text " .. q(ctx.zoneText) .. ", subzone " .. q(ctx.subzone) .. ", minimap " .. q(ctx.minimap))
  local r = B.lookup(ctx)
  if r then
    IS:Print("game data zone: " .. area(r.zoneID, r.zoneVia))
    IS:Print("game data part: " .. area(r.partID, r.partVia))
    if r.volcanic then IS:Print("also on the list that is probably Volcanic (not confirmed, so not counted).") end
  else
    IS:Print("this place isn't in the game data.")
  end
  local names = {}
  for _, b in ipairs(B.LIST) do if ctx.biomes[b.id] then names[#names + 1] = b.name end end
  IS:Print("biomes: " .. (#names > 0 and table.concat(names, ", ") or "none") .. " (" .. tostring(ctx.biomeSource) .. ")")
end

-- Built-in biomes only (no overrides), as a set, and the source.
function B.builtin(ctx)
  local r = B.lookup(ctx)
  if r then return set(r.list), "game data" end
  if ctx.instanceType ~= "none" and ctx.instanceName then
    local room = ctx.subzone and ctx.subzone ~= "" and ROOM_IDX[B.norm(ctx.subzone)]
    if room then return set(room), "room table" end
    local list = INST_IDX[B.norm(ctx.instanceName)]
    if list then return set(list), "instance table" end
    return {}, "unknown instance"
  end
  local list = SUB_IDX[B.norm(ctx.subzone)] or ZONE_IDX[B.norm(ctx.zone)]
  if list then return set(list), "zone table" end
  return {}, "unknown zone"
end

-- Biomes here, as a set { id = true }, and where the answer came from.
function B.current(ctx)
  local o = overrides()
  local key = B.areaKey(ctx)
  if o[key] then return set(o[key]), "set by you" end
  -- a zone-wide override (set with no subzone) covers the whole zone
  if ctx.instanceType == "none" or not ctx.instanceName then
    local zkey = B.norm(ctx.zone) .. "|"
    if o[zkey] then return set(o[zkey]), "set by you (zone)" end
  end
  return B.builtin(ctx)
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
  B.record(ctx, key, zoneWide, o[key])
  IS:Fire("RULES")
end

----------------------------------------------------------------------
-- Fix log: each area the player corrected, kept account-wide in
-- GearSwapperPlusDB.biomeReports[key] so it can be sent to the author and the
-- built-in tables fixed. Addons can't send anything themselves: the window
-- shows the text to copy into a GitHub issue.
----------------------------------------------------------------------
B.REPORT_URL = "https://github.com/spyhunt3d-cyber/GearSwapperPlus/issues/new?template=biome-fix.yml"

local function reports()
  if not IS.db then return {} end
  IS.db.biomeReports = IS.db.biomeReports or {}
  return IS.db.biomeReports
end

local function names(list)
  local out = {}
  for _, id in ipairs(list or {}) do out[#out + 1] = B.name(id) end
  return #out > 0 and table.concat(out, ", ") or "none"
end

local function ids(setT)
  local out = {}
  for _, b in ipairs(B.LIST) do
    if setT[b.id] then out[#out + 1] = b.id end
  end
  return out
end

-- Record (or drop, list = nil) the fix for one area.
function B.record(ctx, key, zoneWide, list)
  local r = reports()
  if not list then r[key] = nil return end
  local inInstance = ctx.instanceType ~= "none" and ctx.instanceName
  local tctx = ctx
  if zoneWide and not inInstance then tctx = { instanceType = "none", instanceID = ctx.instanceID, zone = ctx.zone, parentZone = ctx.parentZone, subzone = "" } end
  local builtin = ids((B.builtin(tctx)))
  if table.concat(builtin, ",") == table.concat(list, ",") then r[key] = nil return end -- same as the table
  local mapId
  if C_Map and C_Map.GetBestMapForUnit then
    local ok, m = pcall(C_Map.GetBestMapForUnit, "player")
    if ok and type(m) == "number" then mapId = m end
  end
  local e = r[key] or {}
  e.zone = ctx.zone
  e.subzone = (not zoneWide and not inInstance) and ctx.subzone or nil
  e.instance = inInstance and ctx.instanceName or nil
  e.instanceId = inInstance and ctx.instanceID or nil
  e.room = inInstance and ctx.subzone ~= "" and ctx.subzone or nil
  e.mapId = mapId or e.mapId
  e.zoneWide = (zoneWide and not inInstance) and true or nil
  e.builtin = builtin
  e.biomes = { unpack(list) }
  e.time = time and time() or 0
  r[key] = e
end

-- Sorted list of fixes, oldest first.
function B.reports()
  local out = {}
  for key, e in pairs(reports()) do
    e.key = key
    out[#out + 1] = e
  end
  table.sort(out, function(a, b) return (a.time or 0) < (b.time or 0) end)
  return out
end

function B.clearReports()
  if IS.db then IS.db.biomeReports = {} end
end

-- One line per fix, ready to paste into an issue.
function B.reportLine(e)
  local where
  if e.instance then
    where = e.instance .. (e.instanceId and (" [instance " .. e.instanceId .. "]") or "")
    if e.room then where = where .. " / room " .. e.room end
  else
    where = (e.zone or "?") .. (e.subzone and e.subzone ~= "" and (" / " .. e.subzone) or "")
    if e.zoneWide then where = where .. " (whole zone)" end
  end
  if e.mapId then where = where .. " [map " .. e.mapId .. "]" end
  return where .. ": built-in " .. names(e.builtin) .. " -> should be " .. names(e.biomes)
end

function B.reportText()
  local list = B.reports()
  local mobs = IS.Mobs and IS.Mobs.reportLines() or {}
  if #list == 0 and #mobs == 0 then return "" end
  local build = GetBuildInfo and select(1, GetBuildInfo()) or "?"
  local lines = { "GearSwapper+ " .. tostring(IS.version) .. " fixes (client " .. tostring(build) .. ")" }
  for _, e in ipairs(list) do lines[#lines + 1] = B.reportLine(e) end
  for _, l in ipairs(mobs) do lines[#lines + 1] = l end
  return table.concat(lines, "\n")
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
