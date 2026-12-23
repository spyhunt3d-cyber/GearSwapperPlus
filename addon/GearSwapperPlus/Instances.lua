-- Instances.lua: instance ids (8th return of GetInstanceInfo) for the menus.
-- Anything missing here can still be picked with "Where I am now" while inside.
local _, IS = ...
IS = IS or {}

-- Ids checked against the game's Map table (build 1.60.1.71619).
IS.Instances = {
  { group = "WoW Forever Dungeons", list = {
    { id = 3065, name = "The Hall of Thanes" },
    { id = 2999, name = "Ruins of Lordaeron" },
    { id = 2998, name = "Excavation Site: Wetlands" },
    { id = 2959, name = "City of Dalaran" },
    { id = 2970, name = "The Drowned City" },
    { id = 3039, name = "Krol'dok Stronghold" },
    { id = 2994, name = "Alcaz Prison" },
    { id = 2974, name = "Blackmaw Hold" },
    { id = 3001, name = "The Shaper's Terrace" },
    { id = 3049, name = "Archimonde's Fall" },
  } },
  { group = "WoW Forever Raids", list = {
    { id = 3052, name = "Barrow Deeps" },
    { id = 2981, name = "Hyjal Summit" },
  } },
  { group = "Dungeons", list = {
    { id = 389, name = "Ragefire Chasm" },
    { id = 43,  name = "Wailing Caverns" },
    { id = 36,  name = "The Deadmines" },
    { id = 33,  name = "Shadowfang Keep" },
    { id = 34,  name = "The Stockade" },
    { id = 48,  name = "Blackfathom Deeps" },
    { id = 90,  name = "Gnomeregan" },
    { id = 47,  name = "Razorfen Kraul" },
    { id = 189, name = "Scarlet Monastery" },
    { id = 129, name = "Razorfen Downs" },
    { id = 70,  name = "Uldaman" },
    { id = 209, name = "Zul'Farrak" },
    { id = 349, name = "Maraudon" },
    { id = 109, name = "Sunken Temple" },
    { id = 230, name = "Blackrock Depths" },
    { id = 229, name = "Blackrock Spire" },
    { id = 429, name = "Dire Maul" },
    { id = 289, name = "Scholomance" },
    { id = 329, name = "Stratholme" },
  } },
  { group = "Raids", list = {
    { id = 409, name = "Molten Core" },
    { id = 249, name = "Onyxia's Lair" },
    { id = 469, name = "Blackwing Lair" },
    { id = 309, name = "Zul'Gurub" },
    { id = 509, name = "Ruins of Ahn'Qiraj" },
    { id = 531, name = "Temple of Ahn'Qiraj" },
    { id = 533, name = "Naxxramas" },
  } },
  { group = "Battlegrounds", list = {
    { id = 489, name = "Warsong Gulch" },
    { id = 529, name = "Arathi Basin" },
    { id = 30,  name = "Alterac Valley" },
    { id = 2997, name = "Darkspear Islands" },
  } },
}

-- The id for a name in the list. Rules saved before 0.15.2 have only a name for
-- the new instances, and "Excavation Site" isn't what the game calls it.
local OLD_NAMES = { ["Excavation Site"] = 2998 }
local idByName
function IS.InstanceId(name)
  if type(name) ~= "string" then return nil end
  local norm = IS.Biomes.norm
  if not idByName then
    idByName = {}
    for _, g in ipairs(IS.Instances) do
      for _, e in ipairs(g.list) do idByName[norm(e.name)] = e.id end
    end
    for n, id in pairs(OLD_NAMES) do idByName[norm(n)] = id end
  end
  return idByName[norm(name)]
end

function IS.InstanceName(id)
  for _, g in ipairs(IS.Instances) do
    for _, e in ipairs(g.list) do
      if e.id == id then return e.name end
    end
  end
end
