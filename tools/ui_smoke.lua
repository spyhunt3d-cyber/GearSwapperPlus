-- tools/ui_smoke.lua: builds the window against do-nothing frames and refreshes it
-- in every mode, to catch nil errors. It draws nothing. Run from tools/: lua ui_smoke.lua
SlashCmdList = {}   -- always there in the game, before any addon loads
local ADDON_DIR = os.getenv("IS_ADDON") or "../addon/GearSwapperPlus/"
unpack = unpack or table.unpack

local RET = { GetWidth = 100, GetHeight = 20, IsShown = true, HasFocus = false, IsEnabled = true, GetText = "x", GetFrameLevel = 1 }
local function obj()
  local o = { _scripts = {} }
  return setmetatable(o, { __index = function(t, k)
    if k == "SetScript" then return function(self, n, fn) self._scripts[n] = fn end end
    if k == "GetScript" then return function(self, n) return self._scripts[n] end end
    if k == "HookScript" then return function() end end
    if k == "CreateTexture" or k == "CreateFontString" then return function() return obj() end end
    if k == "GetPoint" then return function() return "CENTER", nil, "CENTER", 0, 0 end end
    if RET[k] ~= nil then local v = RET[k] return function() return v end end
    return function() end
  end })
end
CreateFrame = function() return obj() end
UIParent, GameTooltip, Minimap = obj(), obj(), obj()
UISpecialFrames = {}
GetTime = function() return 0 end
UnitName = function() return "T" end
GetInventoryItemLink = function(_, s) if s == 13 then return "|Hitem:100:0|h[x]|h" end end
GetContainerNumSlots = function() return 4 end
GetContainerItemLink = function(b, s) if b == 0 and s == 1 then return "|Hitem:101:0|h[y]|h" end end
GetContainerNumFreeSlots = function() return 3, 0 end
GetItemInfoInstant = function(i) return 100, "", "", "INVTYPE_TRINKET", 1 end
GetItemInfo = function() return "Thing", nil, 3 end
ITEM_QUALITY_COLORS = { [3] = { r = 0, g = 0.4, b = 1 } }
GetInstanceInfo = function() return "Molten Core", "raid", 9, "", 40, 0, false, 409 end
GetRealZoneText = function() return "Blackrock Mountain" end
GetSubZoneText = function() return "" end
C_Timer = { After = function() end, NewTicker = function() end }

local IS = {}
for _, f in ipairs({ "Core", "News", "Slots", "Items", "Instances", "Specs", "BiomeData", "Biomes", "Mobs", "Tracking", "ItemTags", "Gather", "Conditions", "Rules", "Engine", "Trinkets", "Weapons", "UI/Window", "UI/Prompt", "UI/Trinkets", "UI/WeaponButton", "UI/NakedButton", "UI/BiomeStrip", "UI/Minimap", "UI/Options", "UI/News", "UI/Tour" }) do
  assert(loadfile(ADDON_DIR .. f .. ".lua"))("GearSwapperPlus", IS)
end
IS:InitDB()
local r = IS.Rules.new("Raid")
for _, def in ipairs(IS.Conditions.TYPES) do IS.Rules.addCondition(r, def.id) end
IS.Rules.setSlot(r, 13, "|Hitem:101:0|h[y]|h")
IS.Rules.setSlot(r, 14, "empty")
IS.Engine.update()
IS.UI:Open()
IS.UI:Refresh()
IS.UI.sel = r.id
IS.UI:Refresh()
-- open every condition's value menu and the slot menu
for _, def in ipairs(IS.Conditions.TYPES) do
  if def.options then IS.UI.openMenu(obj(), def.options(), function() end) end
end
-- inline rename: open the box on a row, then lose focus to commit ("x" from the stub)
IS.UI.startRename({ entry = r })
local rb = IS.UI.frame.renameBox
assert(rb.rule == r, "rename box bound to the rule")
rb._scripts.OnEditFocusLost(rb)
assert(r.name == "x", "renamed: " .. tostring(r.name))
print("rename ok")
IS.UI.sel = "base:1"
IS.UI:Refresh()
IS.UI.startRename({ entry = "base:1" })
rb._scripts.OnEditFocusLost(rb)
assert(IS:Set(1).name == "x", "set renamed: " .. tostring(IS:Set(1).name))
print("set rename ok")
IS.UI.sel = "base"
IS.UI:Refresh()
IS:Slash("biome")
IS:Slash("biome add volcanic")
IS:Slash("status")
IS:Slash("help")
GetGameTime = function() return 22, 5 end
IS:Slash("night")
IS:Slash("night 20 5")
IS:Slash("biomeapi")
-- biome menu: drive its picks through a captured onPick
do
  local realOpen, last = IS.UI.openMenu, nil
  IS.UI.openMenu = function(_, opts, onPick) last = { opts = opts, pick = onPick } end
  local function has(id)
    for _, o in ipairs(last.opts) do if o.value == id then return o.checked end end
  end
  GetInstanceInfo = function() return "Westfall", "none", 0, "", 0, 0, false, 0 end
  GetRealZoneText = function() return "Westfall" end
  GetSubZoneText = function() return "Moonbrook" end
  IS.UI.biomeMenu(obj())
  assert(has("forest") and has("waste") and not has("haunted"), "westfall from table")
  last.pick("waste")          -- untick Wasteland just here
  assert(not has("waste") and has("forest"), "wasteland removed here")
  assert(IS.Conditions.context().biomes.waste == nil, "context follows")
  last.pick("#zone")          -- switch to whole zone: zone still has both
  assert(has("waste"), "zone-wide view unaffected by spot fix")
  last.pick("haunted")
  GetSubZoneText = function() return "Sentinel Hill" end
  assert(IS.Conditions.context().biomes.haunted, "zone-wide applies elsewhere in zone")
  GetSubZoneText = function() return "Moonbrook" end
  assert(not IS.Conditions.context().biomes.haunted, "spot fix wins over zone fix")
  last.pick("#reset")         -- zone back to table
  last.pick("#spot")
  last.pick("#reset")         -- spot back to table
  assert(IS.Conditions.context().biomes.waste and not IS.Conditions.context().biomes.haunted, "all reset")
  IS.UI.openMenu = realOpen
  print("biome menu ok")
end
-- stats: outfit totals against what's worn now
do
  local UI = IS.UI
  C_Item = C_Item or {}
  C_Item.GetItemStats = function(link)
    if link:find("item:100") then return { ITEM_MOD_STAMINA_SHORT = 10 } end
    if link:find("item:101") then return { ITEM_MOD_STAMINA_SHORT = 4, ITEM_MOD_AGILITY_SHORT = 7 } end
  end
  ITEM_MOD_STAMINA_SHORT, ITEM_MOD_AGILITY_SHORT = "Stamina", "Agility"
  local worn = UI.sumStats(UI.outfit(nil))
  assert(worn.Stamina == 10, "worn trinket counted")
  local r = IS.Rules.new("Stats test")
  IS.Rules.setSlot(r, 13, "|Hitem:101:0|h[y]|h")
  local o = UI.sumStats(UI.outfit(r))
  assert(o.Stamina == 4 and o.Agility == 7, "rule item replaces worn")
  -- one stat under two keys counts once; decimals are rounded for show
  local real = UI.sumStats
  local stub = GetItemStats
  GetItemStats = function() return { RESISTANCE3_NAME = 6, ITEM_MOD_NATURE_RESISTANCE_SHORT = 6 } end
  if C_Item then C_Item.GetItemStats = nil end
  local dup = UI.sumStats({ "|Hitem:5:0|h[z]|h" })
  assert(dup["Nature Resistance"] == 6, "dup key counted once: " .. tostring(dup["Nature Resistance"]))
  GetItemStats = stub
  assert(UI.statNum(53.88333) == "53.9" and UI.statNum(6) == "6", "number format")
  assert(UI.statName("ITEM_MOD_AGILITY_SHORT") == "Agility" and UI.statName("ITEM_MOD_SPELL_POWER") == "Spell Power", UI.statName("ITEM_MOD_SPELL_POWER"))
  UI.sel = r.id
  UI:Refresh()
  print("stats ok")
end
-- outfits and icons in the window
do
  local UI, R = IS.UI, IS.Rules
  local o = R.newOutfit("Gathering")
  R.captureWorn("outfit:" .. o.id)
  UI.sel = "outfit:" .. o.id
  UI:Refresh()
  R.wear(o.id)
  UI:Refresh()
  local r = R.new("Herbs")
  R.setRuleOutfit(r, o.id)
  UI.sel = r.id
  UI:Refresh()
  local picked
  local realOpen = UI.openMenu
  UI.openMenu = function(_, opts, onPick) picked = { opts = opts, pick = onPick } end
  UI.iconMenu(obj(), "outfit:" .. o.id)
  assert(picked and picked.opts[1].text == "Choose Icon", "icon menu")
  picked.pick("Interface\\Icons\\INV_Pick_02")
  assert(R.iconOf("outfit:" .. o.id) == "Interface\\Icons\\INV_Pick_02", "icon chosen")
  UI.frame.outfitBtn:GetScript("OnClick")(UI.frame.outfitBtn)
  assert(picked.opts[1].text == "Wear an Outfit", "outfit menu")
  UI.frame.newBtn:GetScript("OnClick")(UI.frame.newBtn)
  picked.pick("outfit")
  assert(R.outfitId(UI.sel), "new outfit selected")
  UI.openMenu = realOpen
  R.deleteOutfit(o.id)
  UI.sel = "outfit:" .. o.id
  UI:Refresh()
  assert(not R.outfitId(UI.sel) or R.getOutfit(R.outfitId(UI.sel)), "deleted outfit deselected")
  print("outfits ok")
end
-- character sheet rows
do
  UnitStat = function(_, i) return 50, 60 + i end
  UnitArmor = function() return 900, 1043 end
  GetCritChance = function() return 5.5 end
  GetDodgeChance = function() return 4.25 end
  GetUnitSpeed = function() return 0, 7, 7, 4.72 end
  local rows = IS.UI.sheetRows(nil)
  local names = {}
  for _, r in ipairs(rows) do names[#names + 1] = r.header or r.name end
  local list = table.concat(names, ",")
  assert(list:find("ATTRIBUTES,Strength") and list:find("Crit Chance") and list:find("DEFENSE,Armor") and list:find("Dodge"), list)
  assert(not list:find("Parry"), "zero rows hidden: " .. list)
  assert(list:find("MOVEMENT,Movement Speed"), "speed row: " .. list)
  -- a mounted rule with spurs and a carrot: Mounted Speed changes
  C_TooltipInfo = { GetHyperlink = function(l)
    if l:find("item:11122") then return { lines = { { leftText = "Equip: Increases speed by 3% while mounted." } } } end
    if l:find("item:8:464") then return { lines = { { leftText = "Boots" }, { leftText = "Mithril Spurs" } } } end
    return { lines = { { leftText = "x" } } }
  end }
  local r = IS.Rules.new("Riding")
  IS.Rules.setSlot(r, 13, "|Hitem:11122:0|h[Carrot]|h")
  IS.Rules.setSlot(r, 14, "|Hitem:8:464|h[Boots]|h")
  local ms
  for _, row in ipairs(IS.UI.sheetRows(r)) do if row.name == "Mounted Speed" then ms = row end end
  assert(ms and ms.change == 7, "mounted speed change: " .. tostring(ms and ms.change))
  C_TooltipInfo = nil
  IS.Rules.delete(r.id)
  IS.UI.drawStats()
  print("sheet ok")
end
-- bank items in the slot menu
IsShiftKeyDown = IsShiftKeyDown or function() return false end
GetCursorInfo = GetCursorInfo or function() return nil end
do
  IS.char.bank = { time = 0, items = { { key = "999:0", id = 999, link = "|cffa335ee|Hitem:999::::::::60:::::|h[Bank Ring]|h|r" } } }
  local picked
  local realOpen = IS.UI.openMenu
  IS.UI.openMenu = function(_, opts) picked = opts end
  IS.UI.sel = "base:1"
  IS.UI:Refresh()
  for _, b in pairs(IS.UI.frame.slots or {}) do
    if b.inv == 11 then b:GetScript("OnClick")(b, "LeftButton") end
  end
  IS.UI.openMenu = realOpen
  print("bank menu", picked and #picked or "not opened")
end
-- scale grip: drag bigger, then right-click back to normal
do
  local f = IS.UI.frame
  local scale, cursor = 1, 600
  f.GetScale = function() return scale end
  f.SetScale = function(_, s) scale = s end
  f.GetEffectiveScale = function() return scale end
  f.GetLeft = function() return 100 end
  f.GetTop = function() return 700 end
  GetCursorPosition = function() return cursor end
  local g = f.scaleGrip
  g._scripts.OnMouseDown(g, "LeftButton")
  cursor = 900
  g._scripts.OnUpdate(g)
  assert(scale > 1 and scale <= IS.UI.SCALE_MAX, "grip scales up: " .. scale)
  g._scripts.OnMouseUp(g, "LeftButton")
  assert(IS.db.ui.scale == scale and IS.db.ui.pos[4] == "BOTTOMLEFT", "scale and position saved")
  g._scripts.OnMouseUp(g, "RightButton")
  assert(scale == 1 and IS.db.ui.scale == 1, "right-click resets")
  print("scale grip ok")
end
IS.Minimap.build()
IS.Minimap.toggle()
do -- options page: swap-message box mirrors char.quiet
  InterfaceOptions_AddCategory = function() end
  IS.OptionsPanel.register()
  local cb = assert(IS.OptionsPanel.swapBox, "options checkbox")
  local checked = true
  cb.GetChecked = function() return checked end
  IS.char.quiet = false
  checked = false; cb._scripts.OnClick(cb)
  assert(IS.char.quiet == true, "untick -> quiet")
  checked = true; cb._scripts.OnClick(cb)
  assert(IS.char.quiet == false, "tick -> messages on")
  -- the same settings from the window's Options menu
  IS.UI.optionsMenu(UIParent)
  local before = IS.db.newsPopup
  for _, def in ipairs(IS.OptionsPanel.SETTINGS) do
    if def.key == "news" then def.set(false) end
  end
  assert(IS.db.newsPopup == false, "news setting")
  IS.db.newsPopup = before
  IS.OptionsPanel.openGame()
  print("options ok")
end
do -- biome fix log window
  IS.UI.biomeReport()
  IS.Biomes.edit(IS.Conditions.context(), "add", "volcanic")
  IS.UI.biomeReport()
  assert(IS.UI.reportFrame.report:find("Volcanic", 1, true), "report text")
  IS.Biomes.edit(IS.Conditions.context(), "reset")
  print("biome report ok")
end
do -- What's New window
  local N = IS.News
  assert(N.compare("0.10.0", "0.9.0") == 1 and N.compare("0.9", "0.9.0") == 0 and N.compare("0.8.5", "0.9.0") == -1, "compare")
  IS.version = IS.NEWS[1].version -- no TOC here; test.lua checks News.lua against it
  local n = #N.since("0.8.6")
  assert(n >= 2 and N.since("0.8.6")[n].version == "0.9.0", "since")
  -- first install: no window, version stored
  IS.char.newsSeen, IS.char.sets, IS.char.rules = nil, {}, {}
  N.frame = nil
  N.check()
  assert(IS.char.newsSeen == IS.version and not N.frame, "first install is quiet")
  -- updated: window opens
  IS.char.newsSeen = "0.8.6"
  N.check()
  assert(N.frame and N.frame.since == "0.8.6", "opens after an update")
  N.open("0.8.6", true)
  assert(N.frame.showingAll, "full changelog")
  N.frame._scripts.OnHide()
  assert(IS.char.newsSeen == IS.version, "seen on close")
  -- turned off
  IS.char.newsSeen, IS.db.newsPopup = "0.8.6", false
  N.frame = nil
  N.check()
  assert(not N.frame and IS.char.newsSeen == IS.version, "off")
  IS.db.newsPopup = nil
  print("news ok")
end
do -- drag a rule in the list: gap g = just above rule g+1
  local UI = IS.UI
  local saved = IS.char.rules
  IS.char.rules = {}
  local a, b, c = IS.Rules.new("A"), IS.Rules.new("B"), IS.Rules.new("C")
  local function order()
    local t = {}
    for _, r in ipairs(IS.char.rules) do t[#t + 1] = r.name end
    return table.concat(t)
  end
  UI:Refresh()
  -- the rules start after the sets, the outfits and two headers
  local rs = 1 + IS.Specs.count() + 1 + math.max(1, #IS.Rules.outfits()) + 1 + 1
  UI.frame.listOffset = 0
  assert(UI.dropGap(rs - 1) == 0 and UI.dropGap(rs + 1.2) == 2 and UI.dropGap(99) == 3, "gaps")
  UI.dragStart(c) UI.dragTo(0) UI.dragStop()
  assert(order() == "CAB", "dragged to the top: " .. order())
  UI.dragStart(c) UI.dragTo(3) UI.dragStop()
  assert(order() == "ABC", "dragged to the bottom: " .. order())
  UI.dragStart(a) UI.dragTo(2) UI.dragStop()
  assert(order() == "BAC", "dragged down one: " .. order())
  UI.dragStart(a) UI.dragTo(1) UI.dragStop()
  assert(order() == "BAC", "dropped where it was: " .. order())
  UI.dragStop()
  IS.char.rules = saved
  print("drag ok")
end
do -- the tour: welcome card, every step forward and back, skip
  local T = IS.Tour
  ClearOverrideBindings = ClearOverrideBindings or function() end
  SetOverrideBindingClick = SetOverrideBindingClick or function() end
  local rules = IS.char.rules
  IS.char.rules, IS.db.tourSeen, IS.char.newsSeen = {}, nil, nil
  assert(T.isNew(), "new player")
  IS.char.newsSeen = "0.8.6"
  assert(not T.isNew(), "older version seen: not new")
  IS.char.newsSeen = nil
  T.check()
  assert(IS.db.tourSeen and T.card and IS.char.newsSeen == IS.version, "welcome shown once")
  assert(not T.isNew(), "not again")
  T.card.next._scripts.OnClick()                 -- Start the Tour
  assert(T.step == 1, "step 1")
  for i = 2, #T.STEPS do
    T.next()
    assert(T.step == i, "step " .. i)
    if i == 4 then assert(IS.UI.sel == IS.char.rules[1].id, "example selected for conditions and slots") end
    if i == 8 then assert(IS.UI.sel == "base:" .. IS.Specs.active(), "your own gear for the weapon and trinket step") end
    if T.STEPS[i].title == "Birthday Suit" then
      IS.char.nakedButton = nil
      assert(rawget(T.card, "actFn"), "Show the Button offered")
      T.card.actFn()
      assert(IS.NakedUI.isShown() and IS.NakedUI.button and T.step == i, "button shown, same step")
      assert(rawget(T.card, "actFn") == nil, "no offer once it's shown")
      T.place()
    end
  end
  assert(#IS.char.rules == 1 and IS.char.rules[1].name == T.EXAMPLE, "example rule made")
  T.back()
  assert(T.step == #T.STEPS - 1, "back")
  T.next() T.next()
  assert(T.step == nil, "finish ends it")
  -- a second run keeps the rule you have
  T.start() T.next() T.next()
  assert(#IS.char.rules == 1, "no second example")
  T.card.skip._scripts.OnClick()
  assert(T.step == nil, "skipped")
  IS:Slash("tour")
  assert(T.step == 1, "/gsw tour")
  T.stop()
  IS.char.rules = rules
  -- the button itself: click to undress, again to dress
  local nb = IS.NakedUI.button
  nb._scripts.OnClick(nb, "LeftButton")
  assert(IS.Rules.isNaked(), "button undresses")
  nb._scripts.OnClick(nb, "LeftButton")
  assert(not IS.Rules.isNaked(), "button dresses")
  nb._scripts.OnClick(nb, "RightButton")
  IS.NakedUI.setKey("F5") IS.NakedUI.apply()
  IS:Slash("naked button")
  assert(not IS.NakedUI.isShown(), "/gsw naked button hides it")
  IS:Slash("naked") IS:Slash("naked")
  assert(not IS.Rules.isNaked(), "/gsw naked twice")
  print("tour ok")
end
do -- Ask First button, tracking menu, mob types
  local r = IS.Rules.new("Ask Rule")
  IS.Rules.setAsk(r, true)
  IS.Rules.setTracking(r, 19884)
  IS.Engine.asking = { [r.id] = { rule = r, armor = true, tracking = 19884,
    items = { { inv = 13, item = { id = 100, key = "100:0", link = "|Hitem:100:0|h[x]|h" } },
              { inv = 14, item = { id = 101, key = "101:0", link = "|Hitem:101:0|h[y]|h" } } } } }
  IS.Prompt.refresh()
  assert(IS.Prompt.frame, "prompt built")
  assert(IS.Prompt.whatText(IS.Engine.asking[r.id]):find("2 items", 1, true), "what text")
  IS.Engine.asking = {}
  IS.Prompt.refresh()
  IS.UI.sel = r.id
  IS.UI:Refresh()
  IS.UI.trackingMenu(UIParent)
  local oldII = GetInstanceInfo
  GetInstanceInfo = function() return "Scholomance", "party", 1, "", 5, 0, false, 289 end
  IS.UI:Refresh()
  IS.UI.mobMenu(UIParent)
  IS.Mobs.edit(IS.Conditions.context(), "add", "Beast")
  assert(IS.Biomes.reportText():find("Beast", 1, true), "mob fix in send text")
  IS.UI.biomeReport()
  IS.Mobs.edit(IS.Conditions.context(), "reset")
  GetInstanceInfo = oldII
  print("ask/tracking/mobs ok")
end
do -- why a rule's gear isn't on
  local E, f = IS.Engine, IS.UI.frame
  local r = IS.Rules.new("Why")
  IS.UI.sel = r.id
  local real, real2 = E.blocked, IS.Rules.moveAbove
  local moved
  IS.Rules.moveAbove = function(a, b) moved = b end
  E.blocked = function() return "rule", { id = 77, name = "PVP" }, { 14, 1, 2 } end
  IS.UI:Refresh()
  f.whyBtn._scripts.OnClick(f.whyBtn)
  assert(moved == 77, "move above")
  E.blocked = function() return "hand", nil, { 14 } end
  IS.UI:Refresh()
  f.whyBtn._scripts.OnClick(f.whyBtn)
  E.blocked, IS.Rules.moveAbove = real, real2
  IS.Rules.delete(r.id)
  IS.UI:Refresh()
end
do -- all or any
  local f = IS.UI.frame
  local r = IS.Rules.new("Both")
  IS.UI.sel = r.id
  IS.Rules.addCondition(r, "mounted")
  IS.Rules.addCondition(r, "resting")
  local words = {}
  f.condRows[2].word.SetText = function(_, t) words[#words + 1] = t end
  IS.UI:Refresh()
  assert(words[#words] == "and" and f.allBtn.picked and not f.anyBtn.picked, "all")
  f.anyBtn._scripts.OnClick(f.anyBtn)
  IS.UI:Refresh()
  assert(r.match == "any" and words[#words] == "or" and f.anyBtn.picked, "any")
  f.anyBtn._scripts.OnEnter(f.anyBtn)
  f.anyBtn._scripts.OnLeave(f.anyBtn)
  f.allBtn._scripts.OnClick(f.allBtn)
  assert(r.match == "all", "back to all")
  f.condRows[2].word.SetText = nil
  IS.Rules.delete(r.id)
  IS.UI:Refresh()
end
do -- the zone list
  local C, f = IS.Conditions, IS.UI.frame
  local r = IS.Rules.new("Zones")
  IS.UI.sel = r.id
  IS.Rules.addCondition(r, "zone")
  IS.UI:Refresh()
  local real, pick = IS.UI.openMenu, nil
  IS.UI.openMenu = function(_, _, p) pick = p end
  IS.UI.valueMenu(f, 1)
  pick("Westfall")
  pick("Duskwood")
  assert(#r.conditions[1].value == 2, "two ticked")
  pick(C.TYPE_NAME)
  local e = f.condRows[1].edit
  assert(IS.UI.typing == r.conditions[1], "typing")
  e.GetText = function() return " Raven Hill " end
  e._scripts.OnEditFocusLost(e)
  assert(IS.UI.typing == nil and r.conditions[1].value[3] == "Raven Hill", "typed name added")
  e.GetText = nil
  IS.UI.openMenu = real
  IS.Rules.delete(r.id)
  IS.UI:Refresh()
end
do -- trinket buttons
  local B, T = IS.TrinketUI, IS.Trinkets
  local bound = {}
  ClearOverrideBindings = function() bound = {} end
  SetOverrideBindingClick = function(_, _, key, name) bound[key] = name end
  GetInventoryItemCooldown = function() return 0, 0, 1 end
  GetItemSpell = function() return "Use" end
  local combat = false
  InCombatLockdown = function() return combat end
  -- Alt-Click on the window's trinket slot
  IS.UI.sel = "base:1"
  IS.UI:Refresh()
  IsAltKeyDown = function() return true end
  local slot = IS.UI.frame.slots[13]
  slot._scripts.OnClick(slot, "LeftButton")
  IsAltKeyDown = function() return false end
  assert(T.isOn(13) and not T.isOn(14) and B.buttons[13], "alt-click shows the button")
  local b = B.buttons[13]
  assert(b.glowing, "glows")
  B.askKey(13)
  T.setKey(13, "F")
  B.applyKeys()
  assert(bound.F == "GearSwapperPlusTrinketKey13", "key bound")
  b._scripts.OnEnter(b)
  B.driver._scripts.OnUpdate(B.driver, 0.2)
  b._scripts.OnLeave(b)
  local real, menu = IS.UI.openMenu, nil
  IS.UI.openMenu = function(_, opts, pick) menu = pick end
  b._scripts.PostClick(b, "RightButton")
  menu("glow")
  assert(not b.glowing and T.opts().glow == false, "glow off")
  menu("glow")
  menu(1.3)
  assert(T.opts().scale == 1.3, "size")
  -- in combat nothing protected changes; it catches up afterwards
  combat = true
  menu("off")
  B.setAll(true)
  assert(T.isOn(13) and not T.isOn(14), "no changes in combat")
  B.apply()
  assert(B.pending, "waits for combat to end")
  combat = false
  B.setAll(true)
  assert(B.buttons[14] and not B.pending, "both shown")
  B.setAll(false)
  assert(next(bound) == nil, "keys freed when hidden")
  IS:Slash("trinkets")
  assert(T.anyOn(), "/gsw trinkets")
  -- which side the flyout opens on
  do
    local b1, b2 = B.buttons[13], B.buttons[14]
    B.setAll(true)
    UIParent.GetWidth = function() return 1000 end
    UIParent.GetHeight = function() return 800 end
    b1.GetScale, b2.GetScale = function() return 1 end, function() return 1 end
    local function at(x1, y1, x2, y2)
      b1.GetCenter = function() return x1, y1 end
      b2.GetCenter = function() return x2, y2 end
      return B.sideOf(b1) .. "/" .. B.sideOf(b2)
    end
    assert(at(700, 300, 746, 300) == "up/up", "side by side, low")
    assert(at(700, 600, 746, 600) == "down/down", "side by side, high")
    assert(at(700, 300, 700, 254) == "left/left", "stacked, right half")
    assert(at(200, 300, 200, 254) == "right/right", "stacked, left half")
    menu("side")
    menu("left")
    assert(T.opts().side == "left" and at(200, 300, 246, 300) == "left/left", "picked side wins")
    for _, s in ipairs({ "right", "up", "down", "left" }) do T.opts().side = s B.openFlyout(b1) end
    b1._scripts.OnEnter(b1)
    T.opts().side = nil
  end
  -- biome strip
  local D = IS.BiomeStrip
  D.create()
  D.refresh()
  D.tooltip(D.frame)
  D.menu()
  for _, w in ipairs({ "align", "alpha", "font", "size" }) do
    IS.db.ui.strip.point = { "TOP", "TOP", 0, 0 }
    D.menu() menu(w)          -- the second menu
    menu(2) menu("back")      -- its second choice, then back
  end
  local so = IS.db.ui.strip
  assert(so.alpha == 0.9 and so.fontName == "Friz Quadrata" and so.size == 10 and not so.align, "strip look saved")
  so.alpha, so.font, so.fontName, so.size, so.point = nil, nil, nil, nil, nil
  menu("hide")
  assert(not D.isShown(), "strip hidden")
  IS:Slash("biome strip")
  assert(D.isShown(), "strip shown")
  IS:Slash("biome lock")
  IS:Slash("biome place")
  IS:Slash("biome check")
  assert(D.text({ biomes = { cave = true, city = true } }):find("Cavern", 1, true), "strip text")
  IS.UI.openMenu = real
  print("trinkets and strip ok")
end
do -- weapon button
  local U, W, I = IS.WeaponUI, IS.Weapons, IS.Items
  local combat, bound, attrs = false, {}, {}
  InCombatLockdown = function() return combat end
  ClearOverrideBindings = function() bound = {} end
  SetOverrideBindingClick = function(_, _, key, name) bound[key] = name end
  local realCreate = CreateFrame
  CreateFrame = function(kind, name, ...)
    local f = realCreate(kind, name, ...)
    if name and name:find("^GearSwapperPlusWeapon") then
      local a = {}
      attrs[name] = a
      f.SetAttribute = function(_, k, v) assert(not combat, "attribute set in combat") a[k] = v end
      f.GetAttribute = function(_, k) return a[k] end
      f.WrapScript = function(_, _, script, body) assert(script == "OnClick" and body == W.SNIPPET) a.wraps = (a.wraps or 0) + 1 end
    end
    return f
  end
  local real, menu, opts = IS.UI.openMenu, nil, nil
  IS.UI.openMenu = function(_, list, pick) menu, opts = pick, list end
  local mace, staff = "|cffa335ee|Hitem:500:0|h[Mace]|h|r", "|cffa335ee|Hitem:501:0|h[Staff]|h|r"
  local realInv = GetInventoryItemLink
  GetInventoryItemLink = function(u, s) if s == 16 then return mace end end
  IS:Slash("weapon")
  local f = U.frame
  assert(W.opts().heal.mh.id == 500, "held weapon is the healing one")
  U.setShown(true)
  assert(U.button and not attrs.GearSwapperPlusWeapon["macrotext-regen"], "not set up yet")
  W.setItem("regen", "mh", I.ref(staff))
  U.apply()
  for _, n in ipairs({ "GearSwapperPlusWeapon", "GearSwapperPlusWeaponKey" }) do
    assert(attrs[n]["macrotext-regen"] == "/equipslot 16 Staff" and attrs[n]["macrotext-heal"] == "/equipslot 16 Mace" and attrs[n]["type-heal"] == "macro", n)
  end
  assert(attrs.GearSwapperPlusWeaponHeader.side == "heal" and attrs.GearSwapperPlusWeaponHeader.wraps == 2, "header")
  do -- the big icon is the weapon you hold, the small one what a click swaps to
    local b, icon, held, tex = U.button, I.icon, mace, {}
    I.icon = function(x) return tostring(x):find("501", 1, true) and "staff" or tostring(x):find("500", 1, true) and "mace" or "other" end
    for _, k in ipairs({ "icon", "next" }) do b[k].SetTexture = function(_, v) tex[k] = v end end
    b.next.SetShown = function(_, v) tex.shown = v and true or false end
    local bags, realBag = { mace, staff }, GetContainerItemLink
    GetContainerItemLink = function(bag, s) if bag == 0 then return bags[s] end end
    GetInventoryItemLink = function(u, s) if s == 16 then return held end end
    U.refresh()
    assert(tex.icon == "mace" and tex.next == "staff", "holding the mace")
    held = staff
    U.refresh()
    assert(tex.icon == "staff" and tex.next == "mace", "holding the staff")
    held = "|cffffffff|Hitem:777:0|h[Fishing Pole]|h|r"
    U.refresh()
    assert(tex.icon == "other" and tex.next == "staff", "holding something else")
    -- a weapon that's not with you isn't offered
    bags = { mace }
    U.refresh()
    assert(tex.next == "mace" and tex.shown and attrs.GearSwapperPlusWeaponHeader, "only the mace is with you")
    U.apply()
    assert(attrs.GearSwapperPlusWeaponHeader.side == "regen", "so a click wears the mace")
    held, bags = mace, {}
    U.refresh()
    assert(tex.shown == false, "no staff: no small icon")
    b._scripts.OnEnter(b)
    U.draw()
    bags = { staff }
    U.apply()
    assert(tex.shown and tex.next == "staff" and attrs.GearSwapperPlusWeaponHeader.side == "heal", "staff is back")
    GetContainerItemLink, b.next.SetShown = realBag, nil
    I.icon = icon
    GetInventoryItemLink = function(u, s) if s == 16 then return mace end end
    b.icon.SetTexture, b.next.SetTexture = nil, nil
    U.refresh()
  end
  W.setKey("F")
  U.apply()
  assert(bound.F == "GearSwapperPlusWeaponKey", "key")
  for _, c in ipairs({ f.low.res, f.low.dir, f.low.pct, f.high.res, f.high.dir, f.high.pct, f.secs, f.spells, f.key, f.combat, f.pick[1], f.pick[2], f.pick[3], f.pick[4] }) do
    c._scripts.OnEnter(c) c._scripts.OnLeave(c) c._scripts.OnClick(c, "LeftButton")
  end
  assert(W.opts().low.dir == "above" and W.opts().high.dir == "below", "direction flips")
  f.low.dir._scripts.OnClick(f.low.dir) f.high.dir._scripts.OnClick(f.high.dir)
  f.low.pct._scripts.OnClick(f.low.pct) menu(30)
  assert(W.opts().low.pct == 30, "percent")
  f.low.pct._scripts.OnClick(f.low.pct) menu("type")
  f.edit.GetText = function() return "33%" end
  f.edit._scripts.OnEnterPressed(f.edit)
  assert(W.opts().low.pct == 33, "typed percent")
  f.low.res._scripts.OnClick(f.low.res) menu("health")
  assert(W.opts().low.res == "health", "resource")
  f.secs._scripts.OnClick(f.secs) menu(30)
  assert(W.opts().secs == 30, "seconds")
  f.spells._scripts.OnClick(f.spells) menu("type")
  f.edit.GetText = function() return "Tranquility" end
  f.edit._scripts.OnEnterPressed(f.edit)
  assert(W.spellIndex("tranquility"), "typed spell")
  menu({ off = "Tranquility" })
  assert(not W.spellIndex("tranquility"), "spell removed")
  local b = U.button
  b._scripts.OnEnter(b) b._scripts.OnLeave(b)
  b._scripts.PostClick(b, "RightButton") menu(1.3)
  assert(W.opts().scale == 1.3, "size")
  U.driver._scripts.OnUpdate(U.driver, 0.2)
  combat = true
  U.setShown(false) U.apply() U.refresh()
  assert(W.opts().on and U.pending, "nothing changes in combat")
  combat = false
  U.setShown(false)
  assert(next(bound) == nil, "key freed")
  IS.UI.openMenu, GetInventoryItemLink, CreateFrame = real, realInv, realCreate
  print("weapon button ok")
end
do -- Alt-Click on the character sheet: our cover takes the click, the slot never sees it
  local B, down, hits = IS.TrinketUI, false, 0
  IsAltKeyDown = function() return down end
  CharacterTrinket0Slot, CharacterTrinket1Slot, CharacterMainHandSlot = obj(), obj(), obj()
  for _, s in ipairs({ CharacterTrinket0Slot, CharacterTrinket1Slot, CharacterMainHandSlot }) do s.HookScript = function() error("no hooks on the game's slot") end end
  B.hookSheet()
  local shown = {}
  for inv, c in pairs(B.covers) do
    c.SetShown = function(_, v) shown[inv] = v end
    c.Hide = function() shown[inv] = false end
  end
  assert(B.covers[13] and B.covers[14] and B.covers[16], "three covers")
  B.onAlt()
  assert(shown[13] == false and shown[16] == false, "no Alt: out of the way")
  down = true
  B.onAlt()
  assert(shown[13] and shown[14] and shown[16], "Alt: over the slots")
  local t, w = B.toggle, IS.WeaponUI.toggleSetup
  B.toggle = function(inv) hits = hits + inv end
  IS.WeaponUI.toggleSetup = function() hits = hits + 100 end
  for _, inv in ipairs({ 13, 14, 16 }) do
    local c = B.covers[inv]
    c._scripts.OnEnter(c) c._scripts.OnLeave(c) c._scripts.OnClick(c, "LeftButton")
  end
  assert(hits == 127, "each opens its own")
  c = B.covers[16]
  c._scripts.OnUpdate(c) assert(shown[16], "stays while Alt is down")
  down = false
  c._scripts.OnUpdate(c) assert(shown[16] == false, "gone after Alt+Tab")
  B.toggle, IS.WeaponUI.toggleSetup, c = t, w, nil
  print("character sheet Alt-Click ok")
end
print("ui smoke ok")
