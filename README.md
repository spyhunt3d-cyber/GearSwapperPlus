<p align="center"><img src="docs/logo.png" width="160" alt="GearSwapper+"></p>

# GearSwapper+

A World of Warcraft (WoW Forever) addon that swaps gear in any slot based on where you are and what you're doing.

## What it does
- **Tour**: new players get a short guided tour of the window on their first login. Skip it any time; `/gsw tour` or **Take the Tour** in the Options menu starts it again.
- **Rules**: each rule has conditions (WHEN) and items for any slots (WEAR). When a rule's conditions are true, its items go on. When they stop being true, your normal gear comes back.
- **Conditions**: instance type (dungeon, raid, battleground, arena, open world), a specific dungeon or raid (including WoW Forever's new ones, in every game language), **biome**, zone or subzone, time of day, talent spec or main talent tree, mounted, flight path, resting, swimming, fishing pole equipped, PvP flagged, group type, form/stance, target creature type, enemy type nearby, **mob types of the dungeon or raid you're in**, gathering node, target name. Combine with ALL or ANY, and flip any condition with NOT. A dot on each condition shows whether it's true right now.
- **Priority**: rules higher in the list win a slot when two apply. Drag a rule up or down the list to change the order. A "Mounted" rule that only sets trinket 2 and boots works next to a "Raid" rule that sets everything else.
- **Talent sets**: each talent spec has its own normal gear, and switching spec puts it on. It follows you: change gear yourself in a slot no rule controls and that becomes your normal item for that spec.
- **Combat**: the game doesn't let addons change gear in combat, so swaps wait until combat ends. That includes weapons.
- **Enchants count**: boots with Mithril Spurs and the same boots without are different items.
- **Item notes**: the item list on each slot says what an item is good for: a biome, a zone, or a creature type such as undead.
- **Tracking**: a rule can switch the minimap tracking (Track Undead, Track Beasts, Find Herbs...) while it applies.
- **Ask First**: tick it on a rule and its swaps wait for a click on a floating button (movable, resizable) instead of happening on their own.
- **Trinket buttons**: Alt-Click a trinket slot for an on-screen button with a menu of your other trinkets, a key of your choice and a glow when it's ready.
- **Weapon button**: one button and key that swaps between two weapons, also in combat. It lights up at the mana, health, energy or rage you choose, and after spells you pick such as Innervate. The big icon is the weapon in your hand, the small one is what a click swaps to. `/gsw weapon` sets it up.
- **Birthday Suit**: an on-screen button that takes off everything that can lose durability, so a wipe costs no repairs; click again to dress up. Turn it on in Options or with `/gsw naked button`; right-click it for a key. `/gsw naked` does the same without the button.
- **Battlegrounds**: turn on "No mounted gear in battlegrounds" in the Options menu and your Mounted rules stay off there.
- **Biome strip**: the biomes you're standing in, on screen (from Biomes Forever by tovox). Drag it anywhere, and right-click it for alignment, background opacity, font and font size.

## Biomes
WoW Forever's biomes (Forest and Grassland, Marsh and Swamp, Wasteland, Desert, Snowy, Mountainous, Haunted, Cavernous or Underground, Stronghold or City, Volcanic) come from the game's own area lists. If an area is wrong, fix it in game:

```
/gsw biome                    which biomes you're in
/gsw biome strip              show or hide the on-screen strip (or /biome)
/gsw biome check              the details, to report a wrong one
/gsw biome add volcanic       add a biome to this subzone or instance
/gsw biome zone add forest    same, for the whole zone
/gsw biome reset              back to the built-in table
/gsw options                  the settings page in the game's Options window
/gsw news                     what changed in this version (the What's New window)
/gsw biomelog                 your fixes as text, to send in a "Biome fix" issue
```

## Night and day
The Time of Day condition follows the game's own day/night cycle (`C_DateAndTime.IsDayTime`). If the client can't report it, it falls back to the server clock: night 21:00 to 06:00 by default, changed with `/gsw night <start> <end>`, e.g. `/gsw night 20 5`.

## Install
1. Download the `GearSwapperPlus-v…zip` file from the [latest release](https://github.com/spyhunt3d-cyber/GearSwapperPlus/releases/latest), or get it on CurseForge.
2. Extract it into `World of Warcraft\_forever_\Interface\AddOns\`. You should end up with `AddOns\GearSwapperPlus\GearSwapperPlus.toc`.
3. Restart the game fully. A welcome card offers a short tour; or type `/gsw` to open the window.

## Troubleshooting
- **The wrong gear goes on when you switch specs, with another gear addon on (such as OneForAll)**: update to 0.16.1. If a set already has the wrong gear, switch to that spec, put the right gear on and type `/gsw normal`. Turn off gear switching in the other addon to avoid the double swap.
- **Alt-Click on a trinket or weapon slot also opens a loot addon**: fixed in 0.15.6.
- **Memory slowly climbs, then drops back**: that's normal cleanup by the game, not a leak. Since 0.15.5 it climbs much more slowly.
- **"Can't find..." for gear you're wearing, or Mounted gear during a flight**: both fixed in 0.15.4.
- **Emotes or raid markers are blocked, with an error naming GearSwapper+**: versions before 0.15.3 could cause this, also with addons that mark targets, such as RestedXP. Update to 0.15.3 or newer.
- **A rule isn't swapping**: select it in the window. The dots show which condition isn't true, and the bottom of the window says why the gear isn't going on.

## Commands
`/gsw` (or `/gearswapper`) opens the window (or click the minimap button; right-click pauses). `/gsw status`, `/gsw pause`, `/gsw resume`, `/gsw normal`, `/gsw where`, `/gsw quiet`, `/gsw minimap`, `/gsw weapon`, `/gsw trinkets`, `/gsw options`, `/gsw news`, `/gsw tour`, `/gsw naked`, `/biome`, `/gsw help`.

## Credits
- **spyhunt3d-cyber**: author
- **[tovox](https://github.com/tovoxious)**: collaborator, creator of Biomes Forever (the biome strip and biome data)

## License
MIT. See `LICENSE`. Item tag data from Biome Ahead (MIT), biome data and strip from Biomes Forever by tovox (MIT), and Raid-Helper's General emotes in `Art/RaidHelper` (used with Raid-Helper's permission, not MIT): see `THIRD-PARTY-NOTICES.md`.
