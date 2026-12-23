-- BiomeData.lua: which biomes each area of the game is on, by area id.
-- From Biomes Forever 1.0.0 by tovox (MIT, see THIRD-PARTY-NOTICES.md), made from
-- WoW Forever's own game data, build 1.60.1.71619. Each area's list already includes
-- the biomes of the areas around it. Biomes.lua does the lookup.
-- Made by tools/gen_biomes.py: run it after a patch instead of editing this file.
local _, IS = ...
IS = IS or {}

local D = {}
IS.BiomeData = D

D.BUILD = "1.60.1.71619"

-- [map id] = { default = area id, zones = { [area id] = { biomes, parts, rooms } } }
D.MAPS = {
  [0] = { -- Eastern Kingdoms
    zones = {
      [1] = { "forest", "mountain", "snowy" }, -- Dun Morogh
      [3] = { "desert", "mountain", "waste" }, -- Badlands
      [4] = { "desert", "waste" }, -- Blasted Lands
      [8] = { "forest", "haunted", "marsh" }, -- Swamp of Sorrows
      [10] = { "forest", "haunted" }, -- Duskwood
      [11] = { "forest", "marsh" }, -- Wetlands
      [12] = { "forest" }, -- Elwynn Forest
      [25] = { "city", "mountain", "volcanic" }, -- Blackrock Mountain
      [28] = { "forest", "haunted", "waste" }, -- Western Plaguelands
      [33] = { "forest", "mountain", -- Stranglethorn Vale
        parts = {
          [35] = { "city", "forest", "mountain" }, -- Booty Bay
        },
      },
      [36] = { "mountain", "snowy" }, -- Alterac Mountains
      [38] = { "forest", "mountain" }, -- Loch Modan
      [40] = { "forest", "waste" }, -- Westfall
      [41] = { "haunted", "mountain", "waste" }, -- Deadwind Pass
      [44] = { "forest", "mountain" }, -- Redridge Mountains
      [45] = { "forest", "mountain" }, -- Arathi Highlands
      [46] = { "mountain", "volcanic", "waste" }, -- Burning Steppes
      [47] = { "forest", "mountain" }, -- The Hinterlands
      [51] = { "mountain", "volcanic", "waste" }, -- Searing Gorge
      [85] = { "forest", "haunted", "waste" }, -- Tirisfal Glades
      [130] = { "forest", "haunted", "waste" }, -- Silverpine Forest
      [139] = { "forest", "haunted", "waste" }, -- Eastern Plaguelands
      [267] = { "forest", "mountain" }, -- Hillsbrad Foothills
      [1477] = { "city", "haunted", "marsh" }, -- The Temple of Atal'Hakkar
      [1497] = { "cave", "city", "haunted", "waste" }, -- Undercity
      [1519] = { "city", "forest" }, -- Stormwind City
      [1537] = { "cave", "city", "volcanic" }, -- Ironforge
      [1583] = { "cave", "city", "volcanic" }, -- Blackrock Spire
      [1584] = { "cave", "city", "volcanic" }, -- Blackrock Depths
      [16591] = { "forest", "marsh" }, -- Riverglades
      [16756] = { "city", "forest", "haunted" }, -- Ruins of Gilneas
      [17065] = { "city", "forest", "haunted" }, -- Gilneas
    },
  },
  [1] = { -- Kalimdor
    zones = {
      [14] = { "desert", "waste" }, -- Durotar
      [15] = { "forest", "marsh" }, -- Dustwallow Marsh
      [16] = { "forest", "mountain" }, -- Azshara
      [17] = { "desert", "mountain", "waste" }, -- The Barrens
      [141] = { "forest" }, -- Teldrassil
      [148] = { "forest", "marsh" }, -- Darkshore
      [215] = { "forest", "mountain" }, -- Mulgore
      [331] = { "forest" }, -- Ashenvale
      [357] = { "forest", "marsh" }, -- Feralas
      [361] = { "forest", "haunted", "waste" }, -- Felwood
      [400] = { "desert", "mountain" }, -- Thousand Needles
      [405] = { "desert", "waste" }, -- Desolace
      [406] = { "forest", "mountain" }, -- Stonetalon Mountains
      [440] = { "desert", "waste", -- Tanaris
        parts = {
          [976] = { "city", "desert", "waste" }, -- Gadgetzan
        },
      },
      [490] = { "forest", "marsh" }, -- Un'Goro Crater
      [493] = { "forest" }, -- Moonglade
      [616] = { "forest", "mountain" }, -- Mount Hyjal
      [618] = { "forest", "mountain", "snowy", -- Winterspring
        parts = {
          [2255] = { "city", "forest", "mountain", "snowy" }, -- Everlook
        },
      },
      [1377] = { "desert", "waste" }, -- Silithus
      [1637] = { "city", "desert", "waste" }, -- Orgrimmar
      [1638] = { "city", "mountain" }, -- Thunder Bluff
      [1657] = { "city", "forest" }, -- Darnassus
      [2159] = { "cave", "volcanic" }, -- Onyxia's Lair
      [3478] = { "city", "desert" }, -- Gates of Ahn'Qiraj
      [16651] = { "forest", "haunted", "waste" }, -- Shen'dralas
    },
  },
  [30] = { default = 2597, -- Alterac Valley
    zones = {
      [2597] = { "forest", "mountain", "snowy" }, -- Alterac Valley
      [2817] = {}, -- ***On Map Dungeon***
    },
  },
  [33] = { default = 209, -- Shadowfang Keep
    zones = {
      [209] = { "city", "forest", "haunted" }, -- Shadowfang Keep
    },
  },
  [34] = { default = 717, -- Stormwind Stockade
    zones = {
      [717] = { "cave", "city" }, -- The Stockade
    },
  },
  [35] = { default = 717, -- <unused>StormwindPrison
    zones = {
      [717] = { "cave", "city" }, -- The Stockade
    },
  },
  [36] = { default = 1581, -- Deadmines
    zones = {
      [206] = {}, -- Westfall
      [207] = {}, -- The Great Sea
      [208] = {}, -- Unused Ironcladcove
      [210] = {}, -- ***On Map Dungeon***
      [1581] = { "cave", "city" }, -- The Deadmines
    },
  },
  [43] = { default = 718, -- Wailing Caverns
    zones = {
      [718] = { "cave", "marsh" }, -- Wailing Caverns
    },
  },
  [47] = { default = 491, -- Razorfen Kraul
    zones = {
      [491] = { "city", "waste" }, -- Razorfen Kraul
    },
  },
  [48] = { default = 719, -- Blackfathom Deeps
    zones = {
      [719] = { "city" }, -- Blackfathom Deeps
    },
  },
  [70] = { default = 1337, -- Uldaman
    zones = {
      [1337] = { "cave", "city", "desert" }, -- Uldaman
    },
  },
  [90] = { default = 721, -- Gnomeregan
    zones = {
      [721] = { "cave", "city" }, -- Gnomeregan
    },
  },
  [109] = { default = 1477, -- Sunken Temple
    zones = {
      [1477] = { "city", "haunted", "marsh" }, -- The Temple of Atal'Hakkar
    },
  },
  [129] = { default = 722, -- Razorfen Downs
    zones = {
      [722] = { "city", "haunted", "waste" }, -- Razorfen Downs
    },
  },
  [189] = { default = 796, -- Scarlet Monastery
    zones = {
      [796] = { "city", "haunted" }, -- Scarlet Monastery
    },
  },
  [209] = { default = 1176, -- Zul'Farrak
    zones = {
      [1176] = { "city", "desert", "haunted", "waste" }, -- Zul'Farrak
    },
  },
  [229] = { default = 1583, -- Blackrock Spire
    zones = {
      [1583] = { "cave", "city", "volcanic" }, -- Blackrock Spire
    },
  },
  [230] = { default = 1584, -- Blackrock Depths
    zones = {
      [1584] = { "cave", "city", "volcanic" }, -- Blackrock Depths
    },
  },
  [249] = { default = 2159, -- Onyxia's Lair
    zones = {
      [2159] = { "cave", "volcanic" }, -- Onyxia's Lair
    },
  },
  [289] = { default = 2057, -- Scholomance
    zones = {
      [2057] = { "city", "haunted" }, -- Scholomance
    },
  },
  [309] = { default = 1977, -- Zul'Gurub
    zones = {
      [1977] = { "city", "forest", "haunted" }, -- Zul'Gurub
    },
  },
  [329] = { default = 2017, -- Stratholme
    zones = {
      [2017] = { "city", "haunted", "waste" }, -- Stratholme
    },
  },
  [349] = { default = 2100, -- Maraudon
    zones = {
      [2100] = { "cave", "haunted", "marsh" }, -- Maraudon
    },
  },
  [389] = { default = 2437, -- Ragefire Chasm
    zones = {
      [2437] = { "cave" }, -- Ragefire Chasm
    },
  },
  [409] = { default = 2717, -- Molten Core
    zones = {
      [2717] = { "cave", "volcanic" }, -- Molten Core
    },
  },
  [429] = { default = 2557, -- Dire Maul
    zones = {
      [2557] = { "city", "forest", "haunted" }, -- Dire Maul
    },
  },
  [469] = { default = 2677, -- Blackwing Lair
    zones = {
      [2677] = { "cave", "city", "volcanic" }, -- Blackwing Lair
    },
  },
  [489] = { default = 3277, -- Warsong Gulch
    zones = {
      [3277] = { "city", "forest" }, -- Warsong Gulch
    },
  },
  [509] = { default = 3429, -- Ruins of Ahn'Qiraj
    zones = {
      [3429] = { "city", "desert" }, -- Ruins of Ahn'Qiraj
    },
  },
  [529] = { default = 3358, -- Arathi Basin
    zones = {
      [3358] = { "forest", "mountain" }, -- Arathi Basin
    },
  },
  [531] = { default = 3428, -- Ahn'Qiraj Temple
    zones = {
      [3428] = { "city", "desert" }, -- Ahn'Qiraj
      [16076] = { "city", "desert" }, -- Temple of Ahn'Qiraj
    },
  },
  [533] = { default = 3456, -- Naxxramas
    zones = {
      [3456] = { "city", "haunted" }, -- Naxxramas
    },
  },
  [2832] = { default = 16017, -- Nightmare Grove
    zones = {
      [16003] = {}, -- Azshara
      [16004] = {}, -- Mount Hyjal
      [16017] = { "desert" }, -- Desolace
      [16018] = {}, -- Feralas
      [16028] = {}, -- Eastern Plaguelands
      [16029] = {}, -- The Hinterlands
      [16147] = {}, -- Elwynn Forest
      [16148] = {}, -- Duskwood
      [16149] = {}, -- Westfall
      [16169] = {}, -- Ashenvale
    },
  },
  [2853] = { default = 16115, -- Deadwind Pass
    zones = {
      [16113] = {}, -- Redridge Mountains
      [16114] = {}, -- Deadwind Pass
      [16115] = { "desert" }, -- Blasted Lands
      [16116] = {}, -- Swamp of Sorrows
      [16117] = {}, -- Stranglethorn Vale
      [16118] = {}, -- Elwynn Forest
      [16119] = {}, -- Duskwood
    },
  },
  [2921] = { default = 16394, -- Naxxramas
    zones = {
      [16394] = { "city", "haunted" }, -- Naxxramas
    },
  },
  [2959] = { default = 16544, -- City of Dalaran
    zones = {
      [16544] = { "city" }, -- City of Dalaran
      [16560] = { "city" }, -- City of Dalaran
      [16562] = {}, -- Hillsbrad Foothills
    },
  },
  [2970] = { default = 16550, -- The Drowned City
    zones = {
      [16550] = { "city", "haunted", "marsh" }, -- The Drowned City
    },
  },
  [2974] = { default = 16554, -- Blackmaw Hold
    zones = {
      [16554] = { "cave", "city", "forest", "mountain" }, -- Blackmaw Hold
    },
  },
  [2981] = { default = 16597, -- Hyjal Summit
    zones = {
      [16597] = { "forest", "mountain", -- Hyjal Summit
        parts = {
          [16587] = { "forest", "mountain", "snowy" }, -- Southern Peaks
          [16590] = { "forest", "haunted", "mountain" }, -- Verdant Labyrinth
          [16805] = { "cave", "forest", "haunted", "marsh", "mountain" }, -- The Undergrove
        },
      },
    },
  },
  [2991] = { -- Zephras Isle
    zones = {
      [16593] = { "forest", "mountain", -- Zephras Isle
        parts = {
          [16638] = { "city", "forest", "mountain" }, -- Valanaar
        },
        rooms = {
          ["Windshaper Lodge"] = 16638, -- Valanaar
        },
      },
    },
  },
  [2994] = { default = 16620, -- Alcaz Prison
    zones = {
      [16620] = { "cave", "city" }, -- Alcaz Prison
    },
  },
  [2996] = { -- Warsong Gulch (Winter)
    zones = {
      [16603] = { "city", "forest" }, -- Warsong Gulch
    },
  },
  [2997] = { default = 16606, -- Darkspear Islands
    zones = {
      [16606] = { "forest" }, -- Darkspear Islands
    },
  },
  [2998] = { default = 16732, -- Excavation Site: Wetlands
    zones = {
      [16732] = { "forest", "marsh" }, -- Excavation Site: Wetlands
    },
  },
  [2999] = { default = 16611, -- Ruins of Lordaeron
    zones = {
      [16611] = { "city", "haunted", "waste" }, -- Ruins of Lordaeron
    },
  },
  [3001] = { default = 16667, -- The Shaper's Terrace
    zones = {
      [16619] = {}, -- Excavation Site - Bael Modan
      [16667] = { "forest", "marsh" }, -- The Shaper's Terrace
    },
  },
  [3039] = { default = 16842, -- Krol'dok Stronghold
    zones = {
      [16842] = { "city", "forest", "mountain" }, -- Krol'dok Stronghold
    },
  },
  [3049] = { default = 16870, -- Archimonde's Fall
    zones = {
      [16870] = { "forest", "mountain" }, -- Archimonde's Fall
    },
  },
  [3052] = { default = 16871, -- The Barrow Deeps
    zones = {
      [16871] = { "cave", -- The Barrow Deeps
        parts = {
          [17179] = { "cave", "snowy" }, -- Shimmering Cavern
          [17180] = { "cave", "haunted" }, -- The Barrow Deeps
          [17181] = { "cave", "city", "waste" }, -- Vor'danar Prison
          [17182] = { "cave", "city", "waste" }, -- Vault of Chains
          [17183] = { "cave", "forest", "marsh" }, -- Blackmaw Den
          [17184] = { "cave", "city", "snowy" }, -- Seat of the Raven
          [17185] = { "cave", "forest", "marsh" }, -- Fungi Forest
          [17186] = { "cave", "snowy" }, -- Lucent Grotto
          [17187] = { "cave", "marsh" }, -- Silken Hollow
          [17188] = { "cave", "forest", "marsh" }, -- Lair of the Seer
        },
        rooms = {
          ["Enfeeblement Chamber"] = 17181, -- Vor'danar Prison
          ["Prison of Desire"] = 17181, -- Vor'danar Prison
          ["Vor'danaar Prison"] = 17181, -- Vor'danar Prison
        },
      },
    },
  },
  [3065] = { default = 16919, -- The Hall of Thanes
    zones = {
      [16919] = { "cave", "city", "haunted" }, -- The Hall of Thanes
    },
  },
  [3109] = { default = 17191, -- Manor Mistmantle
    zones = {
      [17191] = { "city", "haunted" }, -- Manor Mistmantle
    },
  },
}

-- English names, for when the client can't name an area (it normally does, in its own language).
D.NAMES = {
  [1] = "Dun Morogh",
  [3] = "Badlands",
  [4] = "Blasted Lands",
  [8] = "Swamp of Sorrows",
  [10] = "Duskwood",
  [11] = "Wetlands",
  [12] = "Elwynn Forest",
  [14] = "Durotar",
  [15] = "Dustwallow Marsh",
  [16] = "Azshara",
  [17] = "The Barrens",
  [25] = "Blackrock Mountain",
  [28] = "Western Plaguelands",
  [33] = "Stranglethorn Vale",
  [35] = "Booty Bay",
  [36] = "Alterac Mountains",
  [38] = "Loch Modan",
  [40] = "Westfall",
  [41] = "Deadwind Pass",
  [44] = "Redridge Mountains",
  [45] = "Arathi Highlands",
  [46] = "Burning Steppes",
  [47] = "The Hinterlands",
  [51] = "Searing Gorge",
  [85] = "Tirisfal Glades",
  [130] = "Silverpine Forest",
  [139] = "Eastern Plaguelands",
  [141] = "Teldrassil",
  [148] = "Darkshore",
  [206] = "Westfall",
  [207] = "The Great Sea",
  [208] = "Unused Ironcladcove",
  [209] = "Shadowfang Keep",
  [210] = "***On Map Dungeon***",
  [215] = "Mulgore",
  [267] = "Hillsbrad Foothills",
  [331] = "Ashenvale",
  [357] = "Feralas",
  [361] = "Felwood",
  [400] = "Thousand Needles",
  [405] = "Desolace",
  [406] = "Stonetalon Mountains",
  [440] = "Tanaris",
  [490] = "Un'Goro Crater",
  [491] = "Razorfen Kraul",
  [493] = "Moonglade",
  [616] = "Mount Hyjal",
  [618] = "Winterspring",
  [717] = "The Stockade",
  [718] = "Wailing Caverns",
  [719] = "Blackfathom Deeps",
  [721] = "Gnomeregan",
  [722] = "Razorfen Downs",
  [796] = "Scarlet Monastery",
  [976] = "Gadgetzan",
  [1176] = "Zul'Farrak",
  [1337] = "Uldaman",
  [1377] = "Silithus",
  [1477] = "The Temple of Atal'Hakkar",
  [1497] = "Undercity",
  [1519] = "Stormwind City",
  [1537] = "Ironforge",
  [1581] = "The Deadmines",
  [1583] = "Blackrock Spire",
  [1584] = "Blackrock Depths",
  [1637] = "Orgrimmar",
  [1638] = "Thunder Bluff",
  [1657] = "Darnassus",
  [1977] = "Zul'Gurub",
  [2017] = "Stratholme",
  [2057] = "Scholomance",
  [2100] = "Maraudon",
  [2159] = "Onyxia's Lair",
  [2255] = "Everlook",
  [2437] = "Ragefire Chasm",
  [2557] = "Dire Maul",
  [2597] = "Alterac Valley",
  [2677] = "Blackwing Lair",
  [2717] = "Molten Core",
  [2817] = "***On Map Dungeon***",
  [3277] = "Warsong Gulch",
  [3358] = "Arathi Basin",
  [3428] = "Ahn'Qiraj",
  [3429] = "Ruins of Ahn'Qiraj",
  [3456] = "Naxxramas",
  [3478] = "Gates of Ahn'Qiraj",
  [16003] = "Azshara",
  [16004] = "Mount Hyjal",
  [16017] = "Desolace",
  [16018] = "Feralas",
  [16028] = "Eastern Plaguelands",
  [16029] = "The Hinterlands",
  [16076] = "Temple of Ahn'Qiraj",
  [16113] = "Redridge Mountains",
  [16114] = "Deadwind Pass",
  [16115] = "Blasted Lands",
  [16116] = "Swamp of Sorrows",
  [16117] = "Stranglethorn Vale",
  [16118] = "Elwynn Forest",
  [16119] = "Duskwood",
  [16147] = "Elwynn Forest",
  [16148] = "Duskwood",
  [16149] = "Westfall",
  [16169] = "Ashenvale",
  [16394] = "Naxxramas",
  [16544] = "City of Dalaran",
  [16550] = "The Drowned City",
  [16554] = "Blackmaw Hold",
  [16560] = "City of Dalaran",
  [16562] = "Hillsbrad Foothills",
  [16587] = "Southern Peaks",
  [16590] = "Verdant Labyrinth",
  [16591] = "Riverglades",
  [16593] = "Zephras Isle",
  [16597] = "Hyjal Summit",
  [16603] = "Warsong Gulch",
  [16606] = "Darkspear Islands",
  [16611] = "Ruins of Lordaeron",
  [16619] = "Excavation Site - Bael Modan",
  [16620] = "Alcaz Prison",
  [16638] = "Valanaar",
  [16651] = "Shen'dralas",
  [16667] = "The Shaper's Terrace",
  [16732] = "Excavation Site: Wetlands",
  [16756] = "Ruins of Gilneas",
  [16805] = "The Undergrove",
  [16842] = "Krol'dok Stronghold",
  [16870] = "Archimonde's Fall",
  [16871] = "The Barrow Deeps",
  [16919] = "The Hall of Thanes",
  [17065] = "Gilneas",
  [17179] = "Shimmering Cavern",
  [17180] = "The Barrow Deeps",
  [17181] = "Vor'danar Prison",
  [17182] = "Vault of Chains",
  [17183] = "Blackmaw Den",
  [17184] = "Seat of the Raven",
  [17185] = "Fungi Forest",
  [17186] = "Lucent Grotto",
  [17187] = "Silken Hollow",
  [17188] = "Lair of the Seer",
  [17191] = "Manor Mistmantle",
}
