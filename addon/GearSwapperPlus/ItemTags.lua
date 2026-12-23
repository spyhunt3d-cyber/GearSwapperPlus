-- ItemTags.lua: what makes an item special, for the item menus: its biome,
-- a specific zone, mounted, swimming, day or night, or a creature type/family.
--
-- The item tables below are copied from Biome Ahead (BiomeInfo) v2.0.0 by
-- Lahume-wow, under the MIT License:
--
--   MIT License
--
--   Copyright (c) 2026 Lahume-wow
--
--   Permission is hereby granted, free of charge, to any person obtaining a copy
--   of this software and associated documentation files (the "Software"), to deal
--   in the Software without restriction, including without limitation the rights
--   to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
--   copies of the Software, and to permit persons to whom the Software is
--   furnished to do so, subject to the following conditions:
--
--   The above copyright notice and this permission notice shall be included in all
--   copies or substantial portions of the Software.
--
--   THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
--   IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
--   FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
--   AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
--   LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
--   OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
--   SOFTWARE.
local _, IS = ...
IS = IS or {}

local T = {}
IS.ItemTags = T

local FOREST, MARSH, WASTELAND, DESERT, SNOWY = "FOREST", "MARSH", "WASTELAND", "DESERT", "SNOWY"
local MOUNTAIN, HAUNTED, UNDERGROUND, CITY, VOLCANIC = "MOUNTAIN", "HAUNTED", "UNDERGROUND", "CITY", "VOLCANIC"
local BEAST, DRAGONKIN, DEMON, ELEMENTAL = "BEAST", "DRAGONKIN", "DEMON", "ELEMENTAL"
local GIANT, UNDEAD, HUMANOID, MECHANICAL = "GIANT", "UNDEAD", "HUMANOID", "MECHANICAL"
local DINOSAUR, PLANT, AQUATIC, MURLOC, NAGA, SATYR = "DINOSAUR", "PLANT", "AQUATIC", "MURLOC", "NAGA", "SATYR"
local TROLL, ORC, OGRE, GNOME, DWARF, FURBOLG, WOLF = "TROLL", "ORC", "OGRE", "GNOME", "DWARF", "FURBOLG", "WOLF"
local WORGEN, SWINE, QIRAJI, SILITHID, EARTH = "WORGEN", "SWINE", "QIRAJI", "SILITHID", "EARTH_ELEMENTAL"
local FIRE, MOUNTAIN_GIANT, GOLEM, TITAN = "FIRE_ELEMENTAL", "MOUNTAIN_GIANT", "GOLEM", "TITANFORGED"

----------------------------------------------------------------------
-- Data (Biome Ahead). Entry: { name, keys... } or { name, zones = { areaId... } }
----------------------------------------------------------------------
T.ITEMS = {
  [287043] = { "Predaceous Band", FOREST },
  [279891] = { "Guidance of Ursoc", FOREST },
  [279892] = { "Wisdom of Ursol", FOREST },
  [18470]  = { "Royal Seal of Eldre'Thalas", FOREST },
  [19120]  = { "Rune of the Guard Captain", FOREST },
  [270275] = { "Cleansed Vilebranch Medallion", FOREST },
  [270225] = { "Jewel of the Guard Captain", FOREST },
  [270276] = { "Cleansed Vilebranch Icon", FOREST },
  [270226] = { "Golden Banana", FOREST },
  [277910] = { "Mysticbloom Seed", FOREST },
  [21566]  = { "Rune of Perfection", FOREST },
  [21565]  = { "Rune of Perfection", FOREST },
  [21568]  = { "Rune of Duty", FOREST },
  [21567]  = { "Rune of Duty", FOREST },
  [271905] = { "Enriched Seal", FOREST },
  [271903] = { "Enriched Seal", FOREST },
  [272059] = { "Darkspear Voodoo Seal", FOREST },
  [272061] = { "Darkspear Voodoo Seal", FOREST },
  [271904] = { "Volunteer's Lucky Seal", FOREST },
  [271906] = { "Volunteer's Lucky Seal", FOREST },
  [272062] = { "Relentless Raider's Seal", FOREST },
  [272060] = { "Relentless Raider's Seal", FOREST },
  [278211] = { "Grovewalker Treads", FOREST },
  [278480] = { "Foreststalker Treads", FOREST },

  [12930]  = { "Briarwood Reed", MARSH },
  [286982] = { "Unearthed Barrier", MARSH },
  [278250] = { "Sporebloom Bracers", MARSH },
  [287019] = { "Defias Enforcer's Mask", MARSH, set = 5 },
  [276741] = { "Defias Enforcer's Shoulderpads", MARSH, set = 5 },
  [287020] = { "Defias Enforcer's Chest", MARSH, set = 5 },
  [276746] = { "Defias Enforcer's Legguards", MARSH, set = 5 },
  [287021] = { "Defias Enforcer's Prowlers", MARSH, set = 5 },

  [277950] = { "Wastewanderer Rations", WASTELAND },
  [11302]  = { "Uther's Strength", WASTELAND, HAUNTED },
  [20512]  = { "Sanctified Orb", WASTELAND, HAUNTED },
  [286978] = { "Rotmender's Garb", WASTELAND, HAUNTED, set = 4 },
  [286980] = { "Rotmender's Sash", WASTELAND, HAUNTED, set = 4 },
  [271207] = { "Rotmender's Leggings", WASTELAND, HAUNTED, set = 4 },
  [271214] = { "Rotmender's Treads", WASTELAND, HAUNTED, set = 4 },
  [286979] = { "Rotmender's Gloves", WASTELAND, HAUNTED, set = 4 },
  [278253] = { "Fallen Grove Sabatons", WASTELAND },

  [277844] = { "Mirage Mirror", DESERT },
  [286556] = { "Winds of Tanaris", DESERT },

  [249469] = { "Frozen Heart of the Mountain", SNOWY },
  [274760] = { "Everlook Delivery Bot", SNOWY },
  [278223] = { "Fang of the Forlorn", SNOWY },
  [278224] = { "Yjn'raathma, Sword of the Still Wind", SNOWY },
  [278316] = { "Froststride Sabatons", SNOWY },
  [278611] = { "Legguards of Bitter Cold", SNOWY },
  [278656] = { "Snowrunners", SNOWY },

  [11819]  = { "Second Wind", MOUNTAIN },
  [278268] = { "Girdle of Living Granite", MOUNTAIN },
  [278920] = { "Talusguard Legplates", MOUNTAIN },

  [18472]  = { "Royal Seal of Eldre'Thalas", HAUNTED },
  [278433] = { "Loop of Lingering Echoes", HAUNTED },
  [278450] = { "Phantomspeaker Mask", HAUNTED },

  [18469]  = { "Royal Seal of Eldre'Thalas", UNDERGROUND },

  [279863] = { "Black Horn Necklace", CITY },
  [13966]  = { "Mark of Tyranny", CITY },
  [14557]  = { "The Lion Horn of Stormwind", CITY },
  [19287]  = { "Darkmoon Card: Heroism", CITY },
  [272440] = { "Defender's Grip Stabilizer", CITY },
  [274386] = { "Toy Soldier", CITY },
  [273051] = { "Violet Sorcerer's Mantle", CITY, set = 4 },
  [273044] = { "Violet Sorcerer's Robes", CITY, set = 4 },
  [286989] = { "Violet Sorcerer's Wraps", CITY, set = 4 },
  [286988] = { "Violet Sorcerer's Leggings", CITY, set = 4 },
  [286987] = { "Violet Sorcerer's Sandals", CITY, set = 4 },
  [275006] = { "Krol'dok Warplate Helmet", CITY, set = 4 },
  [287014] = { "Krol'dok Warplate Pauldrons", CITY, set = 4 },
  [275005] = { "Krol'dok Warplate Chest", CITY, set = 4 },
  [287012] = { "Krol'dok Warplate Gauntlets", CITY, set = 4 },
  [287013] = { "Krol'dok Warplate Legplates", CITY, set = 4 },

  [249470] = { "Molten Heart of the Mountain", VOLCANIC },

  [2042]   = { "Staff of Westfall", zones = { 12, 40, 44, 1581 } },
  [251533] = { "Forsaken Greataxe", zones = { 130, 267 } },
  [251534] = { "Gnarled Necromancer's Staff", zones = { 130, 267 } },
  [6321]   = { "Silverlaine's Family Seal", zones = { 85, 130, 209 } },
  [6693]   = { "Agamaggan's Clutch", zones = { 17, 400, 491, 722 } },
  [285089] = { "Swamp Roamer's Band", zones = { 15, 8 } },
  [281598] = { "Rusthowl's Worn Collar", zones = { 616, 16597 } },
  [18706]  = { "Arena Master", zones = { 2177, 3217 } },
  [19024]  = { "Arena Grand Master", zones = { 2177, 3217 } },
  [285331] = { "Mark of the Pack Leader", zones = { 17, 406 }, set = 2 },
  [285330] = { "Signet of the Zhevra", zones = { 17, 406 }, set = 2 },
  [285329] = { "Raptor Hide Cloak", zones = { 17, 406 }, set = 2 },
  [273820] = { "Nightskulker Ring", zones = { 10 } },
  [12846]  = { "Argent Dawn Commission", zones = { 28, 139, 2057, 2017 } },
  [13209]  = { "Seal of the Dawn", zones = { 28, 139, 2057, 2017 } },
  [19812]  = { "Rune of the Dawn", zones = { 28, 139, 2057, 2017 } },
}

T.WATER_ITEMS = {
  [273084] = { "Cloak of Hermitic Bliss" },
  [7052]   = { "Azure Silk Belt" },
  [260308] = { "Hyjal Postal Clasp" },
  [18411]  = { "Spry Boots" },
  [220835] = { "First Sergeant's Mail Sabatons" },
  [223077] = { "Sergeant Major's Mail Sabatons" },
  [19979]  = { "Hook of the Master Angler" },
  [10506]  = { "Deepdive Helmet" },
  [9452]   = { "Hydrocane" },
  [21526]  = { "Band of Icy Depths" },
  [284699] = { "Still Water Band" },
  [286646] = { "Gill's Gills" },
  [286998] = { "Deep Flora Bindings" },
  [278930] = { "Stillwater Striders" },
  [19141]  = { "Luffa" },
  [276274] = { "Surfer Shoes" },
  [259890] = { "Deep-Sea Waders" },
}

T.MOUNT_ITEMS = {
  [11122]  = { "Carrot on a Stick" },
  [282631] = { "Xorothian Footwraps" },
  [287010] = { "Outrider's Gloves" },
  [274648] = { "The Desert Rose", DESERT },
  [284266] = { "Wintersaber Hide Lined Gloves", zones = { 618 } },
  [284102] = { "Signet of the Soulless Rider", zones = { 28, 139, 2017 }, set = 2 },
  [284101] = { "Blade of Senseless Slaughter", zones = { 28, 139, 2017 }, set = 2 },
  [284100] = { "Horseman's Unyielding Shroud", zones = { 28, 139, 2017 }, set = 2 },
}

T.DAY_ITEMS = {
  [278545] = { "Dawnbloom Bracers" },
}

T.NIGHT_ITEMS = {
  [278203] = { "Moonwoven Leggings" },
  [279488] = { "Nightsaber Leggings" },
  [284193] = { "Moongazer's Wand" },
  [18202]  = { "Eskhandar's Left Claw", set = 3 },
  [18203]  = { "Eskhandar's Right Claw", set = 3 },
  [18204]  = { "Eskhandar's Pelt", set = 3 },
  [18205]  = { "Eskhandar's Collar", set = 3 },
}

T.MONSTER_ITEMS = {
  [287043] = { "Predaceous Band", BEAST },
  [1465]   = { "Tigerbane", BEAST },
  [3566]   = { "Raptorbane Armor", BEAST },
  [4771]   = { "Harvest Cloak", BEAST },
  [6314]   = { "Wolfmaster Cape", BEAST },
  [7756]   = { "Dog Training Gloves", BEAST },
  [8180]   = { "Hunting Bow", BEAST },
  [10727]  = { "Goblin Dragon Gun", BEAST },
  [11628]  = { "Houndmaster's Bow", BEAST },
  [11629]  = { "Houndmaster's Rifle", BEAST },
  [11906]  = { "Beastsmasher", BEAST },
  [11907]  = { "Beastslayer", BEAST },
  [12709]  = { "Pip's Skinner", BEAST },
  [15782]  = { "Beaststalker Blade", BEAST },
  [15783]  = { "Beasthunter Dagger", BEAST },
  [16658]  = { "Wildhunter Cloak", BEAST },
  [22314]  = { "Huntsman's Harpoon", BEAST },
  [217314] = { "Moonsight Rifle", BEAST },
  [272998] = { "Bone Knuckles", BEAST },
  [274292] = { "Houndmaster Boomerang", BEAST },
  [274609] = { "Serpentbane Crown", BEAST },
  [275008] = { "Mugg's Crosser", BEAST },
  [275296] = { "Deadwood Boomstick", BEAST },
  [276338] = { "Claw of Shalla'kal", BEAST },
  [279910] = { "Beastslayer's Trident", BEAST },
  [284199] = { "Death Howl's Guise", BEAST },
  [284573] = { "Ursol'lok's Paws", BEAST },
  [285100] = { "Serrated Raptor Teeth", BEAST },
  [286534] = { "Silithid Piercer", BEAST },
  [286613] = { "King Mosh's Tooth", BEAST },
  [287037] = { "Shaper's Robe", BEAST },
  [287060] = { "Rezlak's Spare Knife", BEAST },
  [287064] = { "Beastculler's Knife", BEAST },
  [287071] = { "Goblin Switchblade", BEAST },
  [286568] = { "Blisterpaw Bones", BEAST, HUMANOID },
  [278222] = { "Beastbreaker", BEAST },
  [278278] = { "Libram of the Wild Sky", BEAST },
  [278390] = { "Godhunter Grips", BEAST },
  [278460] = { "Idol of the Wild Court", BEAST },
  [278487] = { "Wild God's Favor", BEAST },
  [278537] = { "Great-Horn Gauntlets", BEAST },
  [278544] = { "Wildfang Chainmail", BEAST },
  [278668] = { "The Tangleclaw", BEAST },
  [278960] = { "Crown of the Blackmaw", BEAST },
  [278963] = { "Totem of Elders", BEAST },
  [278410] = { "Spaulders of the King's Hunt", BEAST },
  [278659] = { "Webwoven Sash", BEAST },
  [291869] = { "Wild God's Blessing", BEAST },
  [19991]  = { "Devilsaur Eye", BEAST },

  [10796]  = { "Drakestone", DRAGONKIN },
  [12061]  = { "Blade of Reckoning", DRAGONKIN },
  [12082]  = { "Wyrmhide Spaulders", DRAGONKIN },
  [12463]  = { "Drakefang Butcher", DRAGONKIN },
  [18348]  = { "Quel'Serrar", DRAGONKIN },
  [22268]  = { "Draconic Infused Emblem", DRAGONKIN },
  [22336]  = { "Draconian Aegis of the Legion", DRAGONKIN },
  [282085] = { "Dragonblood Greatsword", DRAGONKIN },
  [282778] = { "Mark of the Red Flight", DRAGONKIN },
  [278461] = { "Secare'alas, Edge of Shattering Skies", DRAGONKIN },
  [278473] = { "Sky-Shorn Bracers", DRAGONKIN },
  [278476] = { "Bark of the Scale", DRAGONKIN },
  [228165] = { "Dragonslayer's Javelin", DRAGONKIN },
  [17064]  = { "Shard of the Scale", DRAGONKIN },
  [278394] = { "Drake Root Pauldrons", DRAGONKIN },

  [10659]  = { "Shard of the Splithooves", DEMON },
  [10696]  = { "Enchanted Azsharite Felbane Sword", DEMON },
  [10697]  = { "Enchanted Azsharite Felbane Dagger", DEMON },
  [10698]  = { "Enchanted Azsharite Felbane Staff", DEMON },
  [13044]  = { "Demonslayer", DEMON },
  [18394]  = { "Demon Howl Wristguards", DEMON },
  [18467]  = { "Royal Seal of Eldre'Thalas", DEMON },
  [18471]  = { "Royal Seal of Eldre'Thalas", DEMON },
  [18473]  = { "Royal Seal of Eldre'Thalas", DEMON },
  [18715]  = { "Lok'delar, Stave of the Ancient Keepers", DEMON },
  [275742] = { "Demonbane Blade", DEMON },
  [284708] = { "Demonstrike Emblem", DEMON },
  [287035] = { "Demon Worshipper's Necklace", DEMON },
  [287077] = { "Demonbane Knife", DEMON },
  [23206]  = { "Mark of the Champion", DEMON, UNDEAD },
  [23207]  = { "Mark of the Champion", DEMON, UNDEAD },
  [278209] = { "Bandalar's Grasp", DEMON },
  [278264] = { "Vaelorian's Clutches", DEMON },
  [278266] = { "Legionstriders", DEMON },
  [278395] = { "Band of the Bound Wyrm", DEMON },
  [278511] = { "Kaldorei Resistance Leggings", DEMON },
  [278524] = { "Moon Guard Warhelm", DEMON },
  [276337] = { "Thaelemaches' Talisman", DEMON },

  [2169]   = { "Buzzer Blade", ELEMENTAL },
  [5444]   = { "Miner's Cape", ELEMENTAL },
  [9391]   = { "The Shoveler", ELEMENTAL },
  [11745]  = { "Fists of Phalanx", ELEMENTAL },
  [18310]  = { "Fiendish Machete", ELEMENTAL },
  [18323]  = { "Satyr's Bow", ELEMENTAL },
  [279835] = { "Vine Pruner's Cloak", ELEMENTAL },
  [279836] = { "Thorn Protecting Girdle", ELEMENTAL },
  [280071] = { "Flamebreak Talisman", ELEMENTAL },
  [286552] = { "Sandcaster's Mantle", ELEMENTAL },
  [286658] = { "Umbral Scaled Belt", ELEMENTAL },
  [278214] = { "Rootbreaker Boots", ELEMENTAL },
  [278217] = { "Wyr'raendor, the Rotcleaver", ELEMENTAL, UNDEAD },
  [278227] = { "Dreadmire Hatchet", ELEMENTAL },
  [278251] = { "Blightbark Hauberk", ELEMENTAL },
  [278419] = { "Old Gloomlurker Eye", ELEMENTAL },
  [278454] = { "Astralthorn Dagger", ELEMENTAL },
  [278918] = { "Gemcutter's Grips", ELEMENTAL },
  [278919] = { "Pulsewalker Boots", ELEMENTAL },
  [278421] = { "Spaulders of Lost Paths", ELEMENTAL },

  [278614] = { "Strataspike", GIANT },

  [867]    = { "Gloves of Holy Might", UNDEAD },
  [6695]   = { "Stygian Bone Amulet", UNDEAD },
  [7731]   = { "Ghostshard Talisman", UNDEAD },
  [10573]  = { "Boneslasher", UNDEAD },
  [10758]  = { "X'caliboar", UNDEAD },
  [10805]  = { "Eater of the Dead", UNDEAD },
  [11920]  = { "Wraith Scythe", UNDEAD },
  [13017]  = { "Hellslayer Battle Axe", UNDEAD },
  [13209]  = { "Seal of the Dawn", UNDEAD },
  [13243]  = { "Argent Defender", UNDEAD },
  [13246]  = { "Argent Avenger", UNDEAD },
  [13249]  = { "Argent Crusader", UNDEAD },
  [13382]  = { "Cannonball Runner", UNDEAD },
  [13954]  = { "Verdant Footpads", UNDEAD },
  [13957]  = { "Gargoyle Slashers", UNDEAD },
  [14537]  = { "Corpselight Greaves", UNDEAD },
  [18346]  = { "Threadbare Trousers", UNDEAD },
  [18420]  = { "Bonecrusher", UNDEAD },
  [18481]  = { "Skullcracking Mace", UNDEAD },
  [18737]  = { "Bone Slicing Hatchet", UNDEAD },
  [18758]  = { "Specter's Blade", UNDEAD },
  [19812]  = { "Rune of the Dawn", UNDEAD },
  [23078]  = { "Gauntlets of Undead Slaying", UNDEAD },
  [23081]  = { "Handwraps of Undead Slaying", UNDEAD },
  [23082]  = { "Handguards of Undead Slaying", UNDEAD },
  [23084]  = { "Gloves of Undead Cleansing", UNDEAD },
  [249397] = { "Tenets of the Silver Hand", UNDEAD },
  [273817] = { "Graverobber's Shovel", UNDEAD },
  [276398] = { "Scarlet Malice", UNDEAD },
  [276403] = { "Scarlet Bonebreaker", UNDEAD },
  [276419] = { "Lightcrest Hammer", UNDEAD },
  [279864] = { "Monstrous Cleaver", UNDEAD },
  [279880] = { "Ancient Voodoo Pouch", UNDEAD },
  [279885] = { "Ceremonial Mallet", UNDEAD },
  [279888] = { "Tidesoaked Leggings", UNDEAD },
  [284072] = { "Scarlet Judge's Mace", UNDEAD },
  [284091] = { "Scarlet Forgemaster's Bindings", UNDEAD },
  [287000] = { "Skin-Flayed Footguards", UNDEAD },
  [278221] = { "Eventide Blade", UNDEAD },
  [278229] = { "Soulrip Staff", UNDEAD },
  [278254] = { "Footwraps of the Fallen Watch", UNDEAD },
  [278260] = { "Wraithfang Knives", UNDEAD },
  [278435] = { "Bands of the Abyss", UNDEAD },
  [278440] = { "Totem of The Undergrove", UNDEAD },
  [278449] = { "Tunic of the Restless", UNDEAD },
  [278504] = { "Gharalis' Nightmare", UNDEAD },
  [280206] = { "Abysswalker Greathammer", UNDEAD, DEMON },
  [275347] = { "Lichbane", UNDEAD },
  [13544]  = { "Spectral Essence", UNDEAD },
  [273049] = { "Archmagister's Faceted Pendant", UNDEAD },

  [18204]  = { "Eskhandar's Pelt", HUMANOID },
  [18205]  = { "Eskhandar's Collar", HUMANOID },
  [7683]   = { "Bloody Brass Knuckles", HUMANOID },
  [10570]  = { "Manslayer", HUMANOID },
  [10787]  = { "Atal'ai Gloves", HUMANOID },
  [12000]  = { "Limb Cleaver", HUMANOID },
  [13019]  = { "Harpyclaw Short Bow", HUMANOID },
  [18465]  = { "Royal Seal of Eldre'Thalas", HUMANOID },
  [18484]  = { "Cho'Rush's Blade", HUMANOID },
  [18502]  = { "Monstrous Glaive", HUMANOID },
  [18520]  = { "Barbarous Blade", HUMANOID },
  [18694]  = { "Shadowy Mail Greaves", HUMANOID },
  [22322]  = { "The Jaw Breaker", HUMANOID },
  [273033] = { "Gravespike Repeater", HUMANOID },
  [273456] = { "Cell Keeper's Claws", HUMANOID },
  [273809] = { "Hamhock's Cleaver", HUMANOID },
  [274385] = { "Abomination Chain", HUMANOID },
  [275007] = { "Mugg's Jabber", HUMANOID },
  [275040] = { "Head-Harvest Crossbow", HUMANOID },
  [276738] = { "Katerina's Shanker", HUMANOID },
  [279833] = { "Courier's Clasp", HUMANOID },
  [279893] = { "Nama's Cherished Necklace", HUMANOID },
  [279899] = { "Catacomb Cloak", HUMANOID },
  [284702] = { "Slimy Sword", HUMANOID },
  [285095] = { "Twitching Eye", HUMANOID },
  [285328] = { "Taurenbane's Family Cleaver", HUMANOID },
  [286590] = { "Silithid Queen's Husk", HUMANOID },
  [286641] = { "Cannibal's Cleaver", HUMANOID },
  [287006] = { "Resurged Axe", HUMANOID },
  [287072] = { "Bladewhisper's Namesake", HUMANOID },
  [278478] = { "Temerabor, Greatsword of Reckoning", HUMANOID },
  [278541] = { "Vest of Unshackled Beasts", HUMANOID },
  [278553] = { "Prestor's Stride", HUMANOID },
  [278555] = { "Deepscar Knucklebreaker", HUMANOID },
  [284231] = { "Sayaad Charm", HUMANOID },
  [271217] = { "Corpse Chopper", HUMANOID, UNDEAD },

  [7506]   = { "Gnomish Universal Remote", MECHANICAL },
  [9446]   = { "Electrocutioner Leg", MECHANICAL },
  [18537]  = { "Counterattack Lodestone", MECHANICAL },
  [275700] = { "Glaive Thrower Muffler", MECHANICAL },
}

T.FAMILY_ITEMS = {
  [280032] = { "Bolt's Charged Eyeball", DINOSAUR },

  [278217] = { "Wyr'raendor, the Rotcleaver", PLANT },
  [744]    = { "Thunderbrew's Boot Flask", PLANT },
  [11750]  = { "Kindling Stave", PLANT },
  [13171]  = { "Smokey's Lighter", PLANT },
  [18498]  = { "Hedgecutter", PLANT },
  [18538]  = { "Treant's Bane", PLANT },
  [274265] = { "Brush Cutter", PLANT },
  [274270] = { "Weed Whacker", PLANT },
  [274271] = { "Deadhead Blade", PLANT },
  [274759] = { "Everlook Pathcarver", PLANT },

  [9467]   = { "Gahz'rilla Fang", AQUATIC },
  [18324]  = { "Waveslicer", AQUATIC },
  [19289]  = { "Darkmoon Card: Maelstrom", AQUATIC },
  [274963] = { "Rot-Covered Harpoon", AQUATIC },

  [273840] = { "Cursed Murloc Eye", MURLOC },

  [1404]   = { "Tidal Charm", NAGA },
  [3078]   = { "Naga Heartpiercer", NAGA },
  [260205] = { "Highborne Research Tablet", NAGA, SATYR },

  [9372]   = { "Sul'thraze the Lasher", TROLL },
  [9477]   = { "The Chief's Enforcer", TROLL },
  [10455]  = { "Chained Essence of Eranikus", TROLL },
  [11816]  = { "Angerforge's Battle Axe", TROLL, ORC },

  [11684]  = { "Ironfoe", ORC },
  [22321]  = { "Heart of Wyrmthalak", ORC },
  [13198]  = { "Hurd Smasher", ORC, OGRE },
  [13965]  = { "Blackhand's Breadth", ORC, OGRE },

  [275009] = { "Emblem of Slamming", OGRE },

  [10645]  = { "Gnomish Death Ray", GNOME },

  [11815]  = { "Hand of Justice", DWARF },
  [11625]  = { "Enthralled Sphere", DWARF },

  [269741] = { "Scented Runewood Brooch", FURBOLG },

  [267369] = { "Wolfsbane", WOLF, WORGEN },

  [273643] = { "Worgenbane Talisman", WORGEN },

  [10758]  = { "X'caliboar", SWINE },
  [10760]  = { "Swine Fists", SWINE },
  [274152] = { "Roogug's Severed Head", SWINE },

  [274641] = { "Theka's Last Breath", QIRAJI, SILITHID },

  [8708]   = { "Hammer of Expertise", EARTH, FIRE, MOUNTAIN_GIANT },
  [9418]   = { "Stoneslayer", EARTH, GOLEM, TITAN },
  [18388]  = { "Stoneshatter", EARTH, GOLEM, TITAN },
  [17733]  = { "Fist of Stone", EARTH, GOLEM, TITAN },
  [17943]  = { "Fist of Stone", EARTH, GOLEM, TITAN },

  [6953]   = { "Verigan's Fist", FIRE, EARTH },
}

----------------------------------------------------------------------
-- Tags
----------------------------------------------------------------------
-- Biome Ahead's biome keys -> GearSwapper+'s biome ids (Biomes.lua)
T.BIOME = { FOREST = "forest", MARSH = "marsh", WASTELAND = "waste", DESERT = "desert", SNOWY = "snowy",
  MOUNTAIN = "mountain", HAUNTED = "haunted", UNDERGROUND = "cave", CITY = "city", VOLCANIC = "volcanic" }

local CREATURE_NAME = { BEAST = "Beast", DRAGONKIN = "Dragonkin", DEMON = "Demon", ELEMENTAL = "Elemental",
  GIANT = "Giant", UNDEAD = "Undead", HUMANOID = "Humanoid", MECHANICAL = "Mechanical" }

local FAMILY_NAME = { DINOSAUR = "Dinosaurs", PLANT = "Plants", AQUATIC = "Aquatic", MURLOC = "Murlocs",
  NAGA = "Naga", SATYR = "Satyrs", TROLL = "Trolls", ORC = "Orcs", OGRE = "Ogres", GNOME = "Gnomes",
  DWARF = "Dwarves", FURBOLG = "Furbolgs", WOLF = "Wolves", WORGEN = "Worgen", SWINE = "Swine", QIRAJI = "Qiraji",
  SILITHID = "Silithids", EARTH_ELEMENTAL = "Earth elementals", FIRE_ELEMENTAL = "Fire elementals",
  MOUNTAIN_GIANT = "Mountain giants", GOLEM = "Golems", TITANFORGED = "Titan-forged" }

-- An area id as the game names it (any client language), or nil.
local areaNames = {}
local function areaName(id)
  if type(id) == "string" then return id end   -- zones named directly (no known area id)
  if areaNames[id] == nil then
    local name = false
    if C_Map and C_Map.GetAreaInfo then
      local ok, v = pcall(C_Map.GetAreaInfo, id)
      if ok and type(v) == "string" and v ~= "" then name = v end
    end
    if not name and IS.BiomeData then name = IS.BiomeData.NAMES[id] or false end
    areaNames[id] = name
  end
  return areaNames[id] or nil
end

local function lower(s) return (tostring(s or ""):lower()) end

-- Tags for an item: a list of { text, on }, where on = true when it applies
-- in ctx (Conditions.context()) right now. Empty for an ordinary item.
----------------------------------------------------------------------
-- GearSwapper+'s own additions (not from Biome Ahead), from public item
-- pages. Reported effects, not checked in game.
----------------------------------------------------------------------
-- Pauldrons of Shattered Summits: +6 Strength in Mountainous terrain
-- (wowhead.com/forever/item=278915)
T.ITEMS[278915] = T.ITEMS[278915] or { "Pauldrons of Shattered Summits", MOUNTAIN }
-- Krol'dok Speed: +3% movement speed in Stranglethorn Vale and Riverglades
-- (wowhead.com/forever/spell=1319427)
for _, id in ipairs({ 279851, 279861, 279862, 279929 }) do
  T.ITEMS[id] = T.ITEMS[id] or { "Krol'dok Speed", zones = { 33, 16591 } }
end

-- From the game's own item data (build 1.60.1.71619): effects against a creature
-- type that the tables above don't have.
T.ITEMS[13544] = T.ITEMS[13544] or { "Spectral Essence", zones = { 2298 } }   -- only works in Caer Darrow
for id, e in pairs({
  [276786] = { "Quel'Shalla, the Perfect Darkness", DEMON },
  [278969] = { "Idol of Primal Attraction", DEMON },
  [278990] = { "Left Tusk of Umbrinoth", DEMON },
  [280573] = { "Right Tusk of Umbrinoth", DEMON },
  [289302] = { "Quel'Serrar", DRAGONKIN },
}) do T.MONSTER_ITEMS[id] = T.MONSTER_ITEMS[id] or e end
-- Set bonuses: { name, type, pieces needed, item ids }
for _, s in ipairs({
  { "Spirit of Eskhandar", HUMANOID, 2, { 18202, 18203 } },
  { "Defias Leather", HUMANOID, 3, { 10399, 10400, 10401, 10402, 10403 } },
  { "Chain of the Scarlet Crusade", UNDEAD, 3, { 10328, 10329, 10330, 10331, 10332, 10333 } },
  { "Battlegear of Undead Slaying", UNDEAD, 3, { 23087, 23090 } },
  { "Undead Slayer's Armor", UNDEAD, 3, { 23089, 23093 } },
  { "Garb of the Undead Slayer", UNDEAD, 3, { 23088, 23092 } },
  { "Regalia of Undead Cleansing", UNDEAD, 3, { 23085, 23091 } },
  { "Manaflare Regalia", ELEMENTAL, 4, { 280450, 280451, 280452, 280453, 280454, 280455 } },
  { "Grimstitch Armor", HUMANOID, 4, { 280872, 280875, 280876, 280877, 280878, 280879 } },
  { "Demonheart Raiment", DEMON, 4, { 280882, 280883, 280886, 280887, 280888, 280889 } },
  { "Wildstalker Armor", BEAST, 4, { 280893, 280894, 280895, 280896, 280897, 280898 } },
  { "Battlegear of Glory", HUMANOID, 4, { 280899, 280900, 280901, 280902, 280903, 280904 } },
  { "Raiments of Conviction", UNDEAD, 4, { 280919, 280920, 280921, 280922, 280923, 280924 } },
  { "Justice Battlegear", UNDEAD, 4, { 280925, 280926, 280927, 280928, 280929, 280930 } },
  { "The Spiritcaller's Rage", ELEMENTAL, 4, { 280952, 280953, 280954, 280955, 280956, 280957 } },
  { "The Spiritcaller's Storm", ELEMENTAL, 4, { 280958, 280959, 280960, 280961, 280962, 280963 } },
  { "Grovekeeper Ferocity", DEMON, 4, { 280992, 280993, 280994, 280995, 280996, 280997 } },
  { "Grovekeeper Eclipse", DEMON, 4, { 280998, 280999, 281000, 281001, 281002, 281003 } },
}) do
  for _, id in ipairs(s[4]) do T.MONSTER_ITEMS[id] = T.MONSTER_ITEMS[id] or { s[1], s[2], set = s[3] } end
end

-- Short biome words for tags.
T.BIOME_SHORT = { forest = "Forest", marsh = "Swamp", waste = "Wasteland", desert = "Desert", snowy = "Snowy",
  mountain = "Mountain", haunted = "Haunted", cave = "Cavern", city = "City", volcanic = "Volcanic" }
-- Words an item's Equip: line uses for each condition (lower case).
local BIOME_WORDS = { forest = { "forest", "grassland" }, marsh = { "swamp", "marsh" }, waste = { "wasteland" },
  desert = { "desert" }, snowy = { "snow" }, mountain = { "mountain" }, haunted = { "haunt" },
  cave = { "cavern", "underground", "cave" }, city = { "city", "cities", "stronghold" }, volcanic = { "volcan" } }

-- The item's "Equip:" lines (lower case), cached once the client has them.
local equipCache = {}
local function equipLines(itemId)
  if equipCache[itemId] then return equipCache[itemId] end
  local out = {}
  if C_TooltipInfo and C_TooltipInfo.GetHyperlink then
    local ok, data = pcall(C_TooltipInfo.GetHyperlink, "item:" .. itemId)
    if ok and type(data) == "table" and data.lines and #data.lines > 0 then
      for _, l in ipairs(data.lines) do
        local t = l.leftText
        if type(t) == "string" and not (issecretvalue and issecretvalue(t)) then
          local lt = t:lower()
          if lt:find("^equip:") or lt:find("^use:") or lt:find("^chance on hit:") or lt:find("while") or lt:find(" in ") then
            out[#out + 1] = lt
          end
        end
      end
      equipCache[itemId] = out
    end
  end
  return out
end

local function titleCase(s)
  return (s:gsub("(%a)(%a*)", function(a, b) return a:upper() .. b end))
end

-- "+4% Speed" from the first Equip: line that mentions one of `words`, or nil.
function T.bonus(itemId, words)
  for _, line in ipairs(equipLines(itemId)) do
    local hit = false
    for _, w in ipairs(words) do
      if line:find(w, 1, true) then hit = true break end
    end
    if hit then
      local stat, amt = line:match("increases? y?o?u?r? ?([%a ]-) by (%d+%.?%d*%%?)")
      if not amt then amt, stat = line:match("%+(%d+%.?%d*%%?) ([%a ]+)") end
      if not amt then amt = line:match("(%d+%.?%d*%%)") end
      if amt then
        stat = stat and stat:gsub("^%s+", ""):gsub("%s+$", "") or ""
        stat = stat:gsub("^.*movement speed$", "speed"):gsub("^.*run speed$", "speed"):gsub("^mounted speed$", "speed")
        if stat:find("chance to hit") then stat = "hit"
        elseif stat:find("critical") then stat = "crit" end
        for _, cut in ipairs({ " when", " while", " against", " versus", " vs", " in ", " and " }) do
          local i = stat:find(cut, 1, true)
          if i then stat = stat:sub(1, i - 1) end
        end
        if #stat > 18 then stat = stat:match("^(%a+)") or "" end
        return "+" .. amt .. (stat ~= "" and (" " .. titleCase(stat)) or "")
      end
      return nil
    end
  end
end

-- Short tags: what the item gives and when. { text, on, detail } where
-- detail is the longer form (zone names) for tooltips.
function T.tags(itemId, ctx)
  local out = {}
  itemId = tonumber(itemId)
  if not itemId then return out end
  local function add(cond, words, on, detail)
    local amt = T.bonus(itemId, words)
    out[#out + 1] = { text = cond .. (amt and (" " .. amt) or ""), on = on and true or false, detail = detail }
  end
  local function zoneInfo(zones)
    local names, words, on = {}, {}, false
    for _, id in ipairs(zones) do
      local n = areaName(id)
      if n then
        names[#names + 1] = n
        words[#words + 1] = lower(n)
        if ctx and (lower(n) == lower(ctx.zone) or lower(n) == lower(ctx.subzone) or lower(n) == lower(ctx.instanceName)) then on = true end
      end
    end
    return names, words, on
  end
  local function biomeList(entry)
    local list = {}
    for i = 2, #entry do
      local id = T.BIOME[entry[i]]
      if id and T.BIOME_SHORT[id] then list[#list + 1] = id end
    end
    return list
  end

  local e = T.ITEMS[itemId]
  if e then
    if e.zones then
      local names, words, on = zoneInfo(e.zones)
      if #names > 0 then add("Zone", words, on, table.concat(names, ", ")) end
    else
      for _, id in ipairs(biomeList(e)) do
        add(T.BIOME_SHORT[id], BIOME_WORDS[id] or {}, ctx and ctx.biomes and ctx.biomes[id])
      end
    end
  end
  local states = {
    { T.MOUNT_ITEMS, "Mounted", { "mount" }, ctx and ctx.mounted },
    { T.WATER_ITEMS, "Swimming", { "swim", "water", "underwater" }, ctx and ctx.swimming },
    { T.DAY_ITEMS, "Day", { "day" }, ctx and ctx.night == false },
    { T.NIGHT_ITEMS, "Night", { "night" }, ctx and ctx.night },
  }
  for _, st in ipairs(states) do
    local se = st[1][itemId]
    if se then
      local where, on, detail = {}, st[4], nil
      if se.zones then
        local names, _, zon = zoneInfo(se.zones)
        if #names > 0 then where[#where + 1] = "Zone" detail = table.concat(names, ", ") on = on and zon end
      end
      local bl = biomeList(se)
      if #bl > 0 then
        local anyOn = false
        for _, id in ipairs(bl) do
          where[#where + 1] = T.BIOME_SHORT[id]
          if ctx and ctx.biomes and ctx.biomes[id] then anyOn = true end
        end
        on = on and anyOn
      end
      add(st[2] .. (#where > 0 and (" (" .. table.concat(where, ", ") .. ")") or ""), st[3], on, detail)
    end
  end
  local m = T.MONSTER_ITEMS[itemId]
  if m then
    for i = 2, #m do
      local n = CREATURE_NAME[m[i]]
      if n then
        local word = lower(n):gsub("s$", "")
        add(n, { word }, ctx and ((ctx.targetType and lower(ctx.targetType) == lower(n)) or (ctx.nearby and ctx.nearby[lower(n)])))
      end
    end
  end
  local f = T.FAMILY_ITEMS[itemId]
  if f then
    for i = 2, #f do
      local n = FAMILY_NAME[f[i]]
      if n then add(n, { (lower(n):gsub("s$", "")) }, false) end
    end
  end
  return out
end

-- " |cff66d973Forest|r, |cff8c8c99Mounted|r" (green when it applies here), or "".
function T.text(itemId, ctx)
  local list = T.tags(itemId, ctx)
  if #list == 0 then return "" end
  local parts = {}
  for _, t in ipairs(list) do
    parts[#parts + 1] = (t.on and "|cff66d973" or "|cff9aa0a6") .. t.text .. "|r"
  end
  return "  " .. table.concat(parts, ", ")
end
