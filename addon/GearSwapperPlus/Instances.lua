-- Instances.lua: instance ids (8th return of GetInstanceInfo) for the menus.
-- Anything missing here can still be picked with "Where I am now" while inside.
local _, IS = ...
IS = IS or {}

-- WoW Forever's new instances have no published id: they match by name until
-- picked with "Where I am now" (which saves the id).
IS.Instances = {
  { group = "WoW Forever Dungeons", list = {
    { name = "The Hall of Thanes" },
    { name = "Ruins of Lordaeron" },
    { name = "Excavation Site" },
    { name = "City of Dalaran" },
    { name = "The Drowned City" },
    { name = "Krol'dok Stronghold" },
    { name = "Alcaz Prison" },
    { name = "Blackmaw Hold" },
    { name = "The Shaper's Terrace" },
    { name = "Archimonde's Fall" },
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
    { name = "Darkspear Islands" },
  } },
}

function IS.InstanceName(id)
  for _, g in ipairs(IS.Instances) do
    for _, e in ipairs(g.list) do
      if e.id == id then return e.name end
    end
  end
end
