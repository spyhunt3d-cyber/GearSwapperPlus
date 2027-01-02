-- News.lua: generated from CHANGELOG.md by tools/gen_news.lua. Don't edit by hand.
local _, IS = ...
IS = IS or {}
IS.NEWS = {
  { version = "0.16.2", date = "January 2027", items = {
    "|cffffffffWeapon button, two of the same weapon:|r when you carry two copies of one weapon (same name, even the same enchant), the button now takes the right copy from your bags instead of pulling it out of your other hand. With spare copies in your bags, it picks the one with the poison or oil that hand had last.",
  } },
  { version = "0.16.1", date = "December 2026", items = {
    "|cffffffffTalent sets next to other gear addons:|r if another addon, such as OneForAll, also changed your gear when you switched specs, GearSwapper+ took its gear for your own choice and saved it over that spec's set. Your set is now left alone, and its gear goes back on.",
    "If the other addon keeps putting its gear back, GearSwapper+ stops after three times instead of swapping back and forth. A chat message says so, and names the addon when it can.",
    "|cffffffffIf a set was already changed:|r switch to that spec, put the right gear on, and type |cffffd133/gsw normal|r once.",
  } },
  { version = "0.16.0", date = "December 2026", items = {
    "|cffffffffTour for new players:|r on your first login with GearSwapper+, a welcome card offers a short tour. Each step lights up one part of the window and explains it in a line or two: talent sets, rules, conditions, slots, rule order, Here Now, the status bar, the weapon and trinket buttons, Options and Pause. Back, Next and Skip Tour on every step, and Escape skips. Start it again any time with |cffffd133/gsw tour|r or |cffffffffTake the Tour|r in the Options menu.",
    "|cffffffffDrag to reorder rules:|r click a rule in the list and drag it up or down. A line shows where it will land. Up and Down still work.",
    "|cffffffffBirthday Suit:|r an on-screen button, like the weapon button. One click takes off everything that can lose durability (armor, cloak, weapons), so a wipe costs no repairs; click again to dress up. Neck, rings, trinkets, shirt and tabard stay on. Turn it on in Options (Show the Birthday Suit button) or with |cffffd133/gsw naked button|r. Drag it anywhere, right-click for a key, lock and size. |cffffd133/gsw naked|r works without the button. The tour shows it too.",
  } },
  { version = "0.15.6", date = "December 2026", items = {
    "|cffffffffWeapon button, missing weapon:|r a weapon that isn't in your bags no longer shows as the next swap. The small icon comes back when the weapon does. Holding neither of your two weapons, the button now goes to the one you have with you.",
    "|cffffffffWeapon button setup|r marks a weapon you don't have with you in red.",
    "|cffffffffAlt-Click on the character sheet|r opens only GearSwapper+. Loot addons such as Pineapple Express Loot and Gargul saw the same click and opened too.",
  } },
  { version = "0.15.5", date = "December 2026", items = {
    "|cffffffffLighter while you play:|r GearSwapper+ checks your situation twice a second, and each check left a little data for the game to clean up, so its memory slowly climbed and dropped back. Now it only does the full check when something changes, plus a quick look every 5 seconds. Swaps are as fast as before. Thanks to Zedd for the report.",
    "|cffffffffTrinket buttons|r leave less behind too.",
  } },
  { version = "0.15.4", date = "December 2026", items = {
    "|cffffffff\"Can't find...\" for gear you're wearing:|r around a loading screen the game can briefly say you wear nothing, and GearSwapper+ reported every item as missing. It now waits until the game is ready, and an item has to stay gone for 5 seconds before you hear about it. Your saved sets are safe during loading screens too.",
    "|cffffffffFlight paths:|r the game also calls you mounted on a flight, so your Mounted gear went on. Mounted now means riding. For gear in the air there's \"On a Flight Path\".",
    "|cffffffffBiome strip, alignment (right-click it):|r once you've moved the strip, it stays centered when the text gets longer or shorter. Left and right are there too.",
    "|cffffffffBiome strip, background opacity:|r from 100% down to just the text.",
    "|cffffffffBiome strip, font and font size:|r the game's fonts, plus the ones your other addons share.",
    "Thanks to Sera for the reports and ideas.",
  } },
  { version = "0.15.3", date = "December 2026", items = {
    "|cffffffffBlocked emotes and target markers:|r GearSwapper+ could make the game block emotes such as /love, and raid markers set by a macro or another addon (RestedXP, for example), with an error naming GearSwapper+. Fixed. Thanks to Sera for the report.",
  } },
  { version = "0.15.2", date = "December 2026", items = {
    "|cffffffffExcavation Site:|r rules for this dungeon now work inside it. The game calls it \"Excavation Site: Wetlands\", so they never matched. Rules you already have start working without changes.",
    "|cffffffffNew WoW Forever dungeons:|r rules now go by the game's own number instead of the English name, so they work in every language.",
    "|cffffffffThe Stockade:|r rules for creature types know its humanoids right away.",
    "|cffffffffWeapon button icons:|r the big icon is now the weapon in your hand and the small one is what a click swaps to. The small one goes grey if that weapon isn't in your bags.",
    "|cffffffffItem notes:|r 92 more items show which creature type they're good against, most of them through a set bonus. Some zone notes were missing a place, such as Stratholme for the Horseman's set.",
    "Biomes were compared with the latest game build and nothing had changed.",
  } },
  { version = "0.15.1", date = "December 2026", items = {
    "|cffffffffWeapon button for every resource:|r each of the two weapons now lights up on its own rule. Pick mana, health, energy, rage, focus or whatever your bar shows, then above or below, then any number. Mana and health are a percentage; energy, rage and focus are plain points from 1 to 100. A tank can use a shield below 40% health, for example.",
    "Energy and rage only count while your bar shows them, so druids aren't bothered in the wrong form.",
    "How long it stays lit after a spell such as Innervate can be changed too.",
    "The setup window warns you if your two levels overlap.",
  } },
  { version = "0.15.0", date = "December 2026", items = {
    "|cffffffffWeapon button:|r one button and one key that swaps between a mana regen weapon and a healing weapon, in combat too. Set it up with |cffffd133/gsw weapon|r, or Alt-Click your main hand slot. Off hands are optional.",
    "|cffffffffIt lights up when it's time:|r below 20% mana for the regen weapon, and above 50% to swap back. Change both numbers to what you like.",
    "|cffffffffInnervate and other spells:|r it also lights up after you cast Innervate on yourself, or any spell you add. Mages get it sooner while Evocation is ready, so you can swap first and then cast.",
    "|cffffffffWhy you still press it:|r the game doesn't let addons swap weapons in combat on their own.",
  } },
  { version = "0.14.6", date = "December 2026", items = {
    "|cffffffffWeapon rules in combat:|r WoW Forever doesn't let an addon swap your weapon during a fight, only your own key press or macro can. GearSwapper+ still tried, which could cause a \"blocked action\" error. Weapon swaps now wait until combat ends, like armor. Swapping a weapon yourself in combat works as always.",
  } },
  { version = "0.14.5", date = "December 2026", items = {
    "|cffffffffNo mounted gear in battlegrounds:|r a new switch in the Options menu. With it on, your Mounted rules stay off inside battlegrounds, so a carrot or riding boots never replace your PvP gear. Everywhere else they work as before. It's off until you turn it on, and saved per character.",
  } },
  { version = "0.14.4", date = "December 2026", items = {
    "|cffffffffDungeon entrances:|r outside some dungeons the game already uses the dungeon's name, so neither the zone nor the dungeon matched and gear came off at the door. Such a spot now counts as both: Caer Darrow is Scholomance and Western Plaguelands. Its biome is known too. This covers every dungeon and raid in the list, the new WoW Forever ones included.",
    "|cffffffffALL or ANY, in plain sight:|r the Match All / Match Any choice is now two buttons right above a rule's conditions: \"ALL of these are true\" and \"ANY of these is true\". Each line also starts with \"and\" or \"or\", so the rule reads like a sentence.",
    "|cffffffffSee which line is stopping a rule:|r every condition has a dot. Green is true right now, red is what keeps the rule off.",
  } },
  { version = "0.14.3", date = "December 2026", items = {
    "|cffffffffPick zones from a list:|r the Zone condition is now a dropdown like the dungeon list. Tick as many zones as you like, no typing. Where you are now is at the top, with the zone and the part of it you're standing in. \"Type a Name...\" at the bottom is for a place that isn't listed. Zones you typed before still work.",
  } },
  { version = "0.14.2", date = "December 2026", items = {
    "|cffffffffAdding a condition no longer takes your gear off:|r a condition you haven't filled in yet is ignored, so a working rule keeps working while you add to it.",
    "|cffffffffShorter zone names work:|r \"Plaguelands\" covers both Western and Eastern Plaguelands, and \"Stormwind\" finds Stormwind City.",
  } },
  { version = "0.14.1", date = "December 2026", items = {
    "|cffffffffSeveral places in one rule:|r a rule listing two zones, or a zone and a dungeon, never applied under Match All, because you can't be in both at once. Now being in any one of them is enough, and the list shows \"or\" in front of them. Everything else in the rule still has to match.",
    "|cffffffffSee why gear isn't on:|r select a rule that applies here, and the bottom of the window tells you if a higher rule keeps its slots, or if you changed them by hand. One click fixes it: Move Above It, or Use Rule's Gear.",
    "|cffffffffRule order tip:|r the window now says it plainly under the rules list: the top rule wins, so put small rules (one trinket) above full sets.",
    "|cffffffffSwaps after a loading screen:|r entering a dungeon could use up all three tries and leave your old gear on. It now starts over after loading, and keeps retrying for a few minutes.",
    "|cffffffffHere button:|r for a Zone condition it now asks whether you mean the whole zone or only the part you're standing in. It used to pick the smaller part.",
    "Extra spaces around a typed zone name don't matter any more, and long names show from the start.",
  } },
  { version = "0.14.0", date = "December 2026", items = {
    "|cffffffffFlyout side:|r choose where a trinket button's flyout opens. Right-click a button > Flyout Side: Left, Right, Above, Below or Automatic. Automatic now opens beside the button when your two trinkets are stacked, so it no longer covers the other one.",
    "|cffffffffBrighter ready glow:|r a thick, bright frame around the trinket. The old one barely showed in game.",
  } },
  { version = "0.13.1", date = "December 2026", items = {
    "|cffffffffGhost Wolf:|r shamans can pick it in the Form condition. It isn't on the stance bar, so it was missing from the list.",
    "A rogue's Stealth form also counts while Vanish is up.",
  } },
  { version = "0.13.0", date = "December 2026", items = {
    "|cffffffffFishing Pole Equipped:|r a new condition for rules. Equip your pole and the rule's fishing hat, gloves, boots and the rest go on; equip your weapon again and your normal gear comes back, off hand included.",
  } },
  { version = "0.12.1", date = "December 2026", items = {
    "|cffffffffMinimap button drawers:|r the minimap button now goes into the button bag of Leatrix Plus and other addons that collect LibDBIcon buttons. Its position and hidden setting carry over.",
  } },
  { version = "0.12.0", date = "December 2026", items = {
    "|cffffffffTrinket buttons:|r Alt-Click a trinket slot, on the character sheet or in the GearSwapper+ window, to put a button for it on your screen. Click it to use the trinket, drag it anywhere, and right-click it to set a key, change the size, lock it or hide it. |cffffd133/gsw trinkets|r shows or hides both.",
    "|cffffffffTrinket menu:|r point at a trinket button to see the other trinkets in your bags with their cooldowns, and click one to wear it. The game doesn't allow trinket swaps in combat, so a pick there waits and goes on when combat ends (click it again to cancel).",
    "|cffffffffReady glow:|r a trinket with a Use effect glows gold when it's off cooldown. Right-click a button to glow only in combat, or not at all.",
    "|cffffffffBiome strip:|r the biomes you're standing in, in a small strip under the minimap. Drag it anywhere, hover for the full names, right-click for options. |cffffd133/biome|r shows or hides it. Added from Biomes Forever by tovox, with thanks.",
    "|cffffffffBetter biome data:|r biomes now come from the game's own area lists (also from Biomes Forever), in every game language. Towns and raid rooms keep the biomes of the place around them: Gadgetzan is City, Desert and Wasteland, and Booty Bay is City, Forest and Mountainous. Rules with a Biome condition may now apply in more places. Your own biome fixes still win.",
    "|cffffd133/gsw biome check|r prints the details behind the biomes here, to report a wrong one.",
  } },
  { version = "0.11.1", date = "December 2026", items = {
    "The Ask First button starts in the middle of the screen (it was near the bottom) until you drag it somewhere else.",
  } },
  { version = "0.11.0", date = "December 2026", items = {
    "|cffffffffTracking in rules:|r a rule can switch your minimap tracking while it applies (Track Undead, Track Beasts and the other hunter trackings, Find Herbs, Find Minerals). Pick it under WHILE TRUE in the rule.",
    "|cffffffffAsk First:|r tick it on a rule and its swaps and tracking wait for your click. A floating button shows what the rule would change, with |cffffffffSwap|r and |cffffffffSkip|r (Skip lasts until the rule stops and starts again). Drag it anywhere, resize it from its corner grip (right-click the grip for normal size). In combat, armor shows |cffffffffAfter Combat|r: click and it swaps when combat ends. Going back to normal gear never asks.",
    "|cffffffffMob types in dungeons and raids:|r new condition |cffffffffDungeon or Raid Has Mob Type|r. The main creature types of the original instances are built in; the rest is learned from enemy nameplates while you're inside (3 different mobs of a type). Fix any instance with |cffffffffFix Mob Types|r in Here Now. Fixes and new findings go into the Send Fixes window with biome fixes.",
    "Target type and name are treated as unknown when the game hides them from addons.",
  } },
  { version = "0.10.1", date = "December 2026", items = {
    "|cffffffffOptions|r button in the window's title bar: swap messages, What's New after updates, the biome-fix window and the minimap button, all tick on or off right there. The same settings are on the game's Options page (Esc > Options > AddOns > GearSwapper+), which |cffffd133/gsw options|r opens.",
  } },
  { version = "0.10.0", date = "December 2026", items = {
    "|cffffffffWhat's New window:|r after an update, GearSwapper+ shows what changed since the version you last played, once per character. |cffffffffFull Changelog|r lists every version. Turn it off with the tick box, and reopen it with |cffffd133/gsw news|r.",
  } },
  { version = "0.9.0", date = "December 2026", items = {
    "Biome fixes are logged. After you change biomes with Fix Biomes, a window shows your fixes as text to copy into a \"Biome fix\" issue on GitHub, so the built-in table can be corrected. Reopen it any time from the Fix Biomes menu (\"Send My Fixes to the Author\") or with /gsw biomelog. A tick box turns the window off after fixes.",
  } },
  { version = "0.8.6", date = "December 2026", items = {
    "Options > AddOns > GearSwapper+ has a \"Show a message for each swap\" checkbox (same as /gsw quiet, saved per character).",
  } },
  { version = "0.8.5", date = "December 2026", items = {
    "|cffffffffMounted Speed|r in the stats panel: the mount speed bonus from your gear (Carrot on a Stick, riding gloves, Mithril Spurs), and how the selected rule or outfit changes it. Mount speed items add up; run speed items don't.",
  } },
  { version = "0.8.4", date = "December 2026", items = {
    "The slot menu names each item's enchant in green (Mithril Spurs, armor kits, weapon chains and other enchants), for items in your bags and bank too, plus a worn weapon's oil or stone. The same item with and without an enchant shows as two entries.",
    "Enchants that the tooltip shows as a plain green line, with no Enchanted: prefix, are now recognised.",
  } },
  { version = "0.8.3", date = "December 2026", items = {
    "The stats panel shows two columns: NOW (what you're wearing) and CHANGE (with the selected outfit). The OUTFIT column is gone, and the panel is narrower.",
  } },
  { version = "0.8.2", date = "December 2026", items = {
    "|cffffffffMovement Speed|r in the stats panel: your run speed now (100% is normal), and the outfit's, from run-speed items and the Minor Speed boot enchant. Speed bonuses don't stack, so the biggest one counts.",
  } },
  { version = "0.8.1", date = "December 2026", items = {
    "Shorter item tags in the slot menu: what the item gives and when, such as \"Mounted +3% Speed\", \"Undead +81 Attack Power\", \"Snowy\" or \"Ogres\". Biomes are one word, and zone lists are just \"Zone\" (the zone names are in the slot's tooltip). The amount comes from the item's own Equip: line when the game has it.",
    "The slot menu no longer marks the item you're wearing.",
  } },
  { version = "0.8.0", date = "December 2026", items = {
    "|cffffffffStats panel shows the whole character sheet:|r attributes, melee, ranged, spell, defense and resistances, as the game reports them for your character (NOW), with the outfit's value (OUTFIT) and the difference (CHANGE). Stats that are zero both ways are hidden, other item stats such as weapon DPS are listed at the end, and the panel scrolls with the mouse wheel. The outfit column adds its items' stats; talents and conversions such as Agility to crit aren't estimated. In combat, the last clean reading is shown.",
    "|cffffffffEnchants on the character sheet:|r a green E on each enchanted slot (armor kits and weapon chains included), and the enchant beside the slot name. Worn weapons with an oil or sharpening stone show a T and the temporary enchant.",
  } },
  { version = "0.7.2", date = "December 2026", items = {
    "Raid-Helper's General emotes as icons for rules, sets and outfits (accepted, maybe, declined, tentative, late, bench, roles, coloured stars and more), used with Raid-Helper's permission.",
  } },
  { version = "0.7.1", date = "December 2026", items = {
    "More icons to choose from for rules, sets and outfits, grouped like Raid-Helper's emotes: General (ready, not ready, tentative and others), Raid Markers, Roles, Classes, every class's Specs, and magic schools. All are the game's own icons.",
  } },
  { version = "0.7.0", date = "December 2026", items = {
    "|cffffffffBank items in the slot menu:|r each time you open your bank, GearSwapper+ saves a list of what's in it. Slot menus then show fitting bank items under \"In Your Bank\" with when the list was last updated, so you can pick them for a rule or set. A slot whose item is in the bank gets a gold border, and its tooltip says to take it out.",
    "|cffffffffRaid biomes:|r Hyjal Summit (Forest, Mountainous) and The Barrow Deeps (Haunted, Cavernous) now have biomes, and so do their named rooms (Southern Peaks, The Undergrove, Lucent Grotto, Vault of Chains and others). Inside a listed room, the room's biomes replace the raid's. Archimonde's Fall and Manor Mistmantle are added too. Data from forever-codex.com.",
    "|cffffffffStats panel:|r wider, with OUTFIT and CHANGE columns, names that no longer run into the numbers, weapon DPS rounded, and a stat the game reports twice (Nature Resistance) counted once. Close it with the x in its corner (the Stats button brings it back). It moves to the left of the window when there's no room on the right.",
  } },
  { version = "0.6.1", date = "December 2026", items = {
    "|cffffffffTime of Day|r now follows the game's own day and night (the client reports it), instead of guessing from the server clock. |cffffd133/gsw night|r hours are only used if the game can't say.",
    "Hyjal Summit and Barrow Deeps also match by instance ID.",
    "Item tags for Pauldrons of Shattered Summits (Mountainous) and the four Krol'dok Speed items (Stranglethorn Vale, Riverglades).",
  } },
  { version = "0.6.0", date = "December 2026", items = {
    "|cffffffffOutfits:|r save whole sets of gear under a name (New > New Outfit takes what you wear), in a new Outfits section. A rule can wear an outfit with its Outfit button, and the rule's own slots still go on top. Put one on by hand with Wear Now (right-click an outfit, or |cffffd133/gsw wear <name>|r for macros): it wins over every rule until you take it off (|cffffd133/gsw takeoff|r).",
    "|cffffffffIcons|r for rules, talent sets and outfits: click the icon beside the name, or right-click > Choose Icon. Pick from the icons of its own items or a few common ones. Without a choice, the first item's icon is used.",
  } },
  { version = "0.5.0", date = "December 2026", items = {
    "|cffffffffItem tags in the slot menu:|r each item shows what makes it special (its biome, a zone, Mounted, Swimming, Day or Night, or \"vs Elemental\" and other creature types), in green when it applies where you are now. Hover an item in the menu to see its tooltip beside it. Item data from Biome Ahead by Lahume-wow (MIT licence).",
    "|cffffffffStats panel|r to the right of the window: the stats of the outfit you're editing, with the change from what you wear now in green or red. The Stats button shows or hides it.",
    "|cffffffffGathering Node Nearby|r condition: Herb, Ore or Skinnable, for the node or corpse in front of you. Here Now shows the node and what it requires (for example \"Copper Vein (Requires Mining 1)\"). It reads the game's interact-key targeting (on if you use GlowingNodes) or the node under your mouse, and never changes your settings. |cffffd133/gsw node|r shows what the game reports.",
  } },
  { version = "0.4.2", date = "December 2026", items = {
    "The minimap button is now a round GearSwapper+ badge with its own gold rim.",
    "Options > AddOns shows the logo beside the title.",
  } },
  { version = "0.4.1", date = "December 2026", items = {
    "New logo, also shown as the addon's icon in the in-game AddOns list.",
  } },
  { version = "0.4.0", date = "December 2026", items = {
    "ItemSwapper is now |cffffffffGearSwapper+|r. Type |cffffd133/gsw|r or |cffffd133/gearswapper|r to open it; |cffffd133/isw|r still works.",
    "The addon folder is now |cffffd133GearSwapperPlus|r. If you had ItemSwapper installed, delete its folder: settings saved under the old name don't carry over by themselves.",
  } },
  { version = "0.3.1", date = "December 2026", items = {
    "New conditions start blank (\"Select...\") instead of a preset value such as Molten Core. A condition with nothing picked never applies, even with Not.",
  } },
  { version = "0.3.0", date = "December 2026", items = {
    "Tick several dungeons, raids, instance types, biomes or creature types in one condition, instead of adding one condition for each. The menu stays open while you tick.",
    "The window no longer stays on top of everything: whichever window you clicked or dragged last is in front.",
  } },
  { version = "0.2.1", date = "December 2026", items = {
    "Drag the grip in the bottom-right corner to make the whole window bigger or smaller. Right-click it for normal size.",
    "Wider window, so item names and the list buttons aren't cut off.",
  } },
  { version = "0.2.0", date = "December 2026", items = {
    "Spec swaps on WoW Forever are detected, and each talent spec puts on its own set.",
    "Sets take the spec names you set in EllesmereUI (for example Cat and Bear), or the main talent tree. Your own name for a set wins; right-click > Use Spec Name goes back.",
    "Item names and quality colours show in the window, and slot borders take the item's quality colour.",
    "Slot names match the character sheet (Main Hand, Off Hand...), and all buttons, menus and messages follow WoW's wording style.",
    "The list is split into |cffffffffTalent Sets|r and |cffffffffRules|r, and the character sheet is bigger.",
  } },
  { version = "0.1.0", date = "December 2026", items = {
    "First version: rules that swap gear in any slot by condition, with a normal set worn when no rule applies.",
    "Conditions: instance type, specific dungeon or raid (WoW Forever's new ones included), biome, zone, time of day, mounted, flight path, resting, swimming, PvP, group, form, talent spec and tree, target creature type, enemy type nearby (nameplates) and target name.",
    "WoW Forever biomes from a built-in zone table, with |cffffffffFix Biomes|r to correct any area.",
    "Weapons swap in combat; armor waits until combat ends.",
    "Rename rules and sets from the list (double-click or right-click).",
    "Minimap button and an Options > AddOns entry.",
  } },
}
