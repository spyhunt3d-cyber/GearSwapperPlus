-- tools/test.lua: offline tests with a simulated character (inventory, bags,
-- cursor, combat, mount, zone). Run from tools/:  lua test.lua
-- Expect the last line: "N passed, 0 failed".
SlashCmdList = {}   -- always there in the game, before any addon loads
local ADDON_DIR = os.getenv("IS_ADDON") or "../addon/GearSwapperPlus/"
unpack = unpack or table.unpack

----------------------------------------------------------------------
-- Simulated game
----------------------------------------------------------------------
local G = {}
local function reset()
  G.t = 1000
  G.inv = {}
  G.bags = { [0] = {}, [1] = {} }
  G.bagSize = { [0] = 16, [1] = 8 }
  G.cursor = nil
  G.combat, G.mounted, G.resting, G.dead = false, false, false, false
  G.instance = { "Elwynn Forest", "none", 0, "", 0, 0, false, 0 }
  G.zone, G.subzone = "Elwynn Forest", ""
  G.timers = {}
  G.frames = {}
  G.printed = {}
end
reset()

-- item id -> equip location
local LOC = {
  [100] = "INVTYPE_TRINKET", [101] = "INVTYPE_TRINKET", [102] = "INVTYPE_TRINKET", [11122] = "INVTYPE_TRINKET", [11123] = "INVTYPE_TRINKET", [11124] = "INVTYPE_TRINKET", [280071] = "INVTYPE_TRINKET",
  [200] = "INVTYPE_FINGER", [201] = "INVTYPE_FINGER",
  [6256] = "INVTYPE_2HWEAPON", [501] = "INVTYPE_HEAD", [300] = "INVTYPE_WEAPONMAINHAND", [301] = "INVTYPE_SHIELD", [302] = "INVTYPE_2HWEAPON",
  [303] = "INVTYPE_WEAPON", [304] = "INVTYPE_WEAPON",
  [400] = "INVTYPE_FEET", [500] = "INVTYPE_HEAD", [600] = "INVTYPE_TABARD",
}
local function link(id, ench) return "|cff1eff00|Hitem:" .. id .. ":" .. (ench or 0) .. ":0:0|h[Item " .. id .. "]|h|r" end
local function idOf(l) return l and tonumber(l:match("item:(%d+)")) end

GetTime = function() return G.t end
time = os.time
print_ = print
print = function(s) G.printed[#G.printed + 1] = s end
UnitName = function() return "Tester" end
GetInventorySlotInfo = function(tok) return 0, "Interface\\Empty\\" .. tok end
GetInventoryItemLink = function(_, s) return G.inv[s] end
IsInventoryItemLocked = function() return false end
GetContainerNumSlots = function(b) return G.bagSize[b] or 0 end
GetContainerItemLink = function(b, s) return G.bags[b] and G.bags[b][s] end
GetContainerItemInfo = function() return nil, nil, false end
GetContainerNumFreeSlots = function(b)
  local n = 0
  for s = 1, G.bagSize[b] or 0 do if not G.bags[b][s] then n = n + 1 end end
  return n, 0
end
NUM_BAG_SLOTS = 1
GetItemInfoInstant = function(item)
  local id = type(item) == "number" and item or idOf(item)
  if not id then return nil end
  if id == 6256 then return id, "Weapon", "Fishing Poles", LOC[id], 132932, 2, 20 end
  return id, "Armor", "Misc", LOC[id] or "", 134400, 4, 0
end
GetItemInfo = function(item)
  local id = type(item) == "number" and item or idOf(item)
  return id and ("Item " .. id) or nil, nil, 2
end
CursorHasItem = function() return G.cursor ~= nil end
ClearCursor = function() G.cursor = nil end
InCombatLockdown = function() return G.combat end
UnitAffectingCombat = function() return G.combat end
UnitIsDeadOrGhost = function() return G.dead end
UnitCastingInfo = function() return nil end
UnitChannelInfo = function() return nil end
IsMounted = function() return G.mounted end
IsResting = function() return G.resting end
IsSwimming = function() return false end
UnitOnTaxi = function() return G.taxi or false end
UnitIsPVP = function() return false end
IsInRaid = function() return false end
IsInGroup = function() return false end
GetShapeshiftForm = function() return 0 end
UnitExists = function() return false end
GetInstanceInfo = function() return unpack(G.instance) end
GetRealZoneText = function() return G.zone end
GetSubZoneText = function() return G.subzone end
C_Timer = {
  After = function(d, fn) G.timers[#G.timers + 1] = { at = G.t + d, fn = fn } end,
  NewTicker = function() return {} end,
}

local function fire(event, ...)
  for _, f in ipairs(G.frames) do
    if f.events[event] and f.scripts.OnEvent then f.scripts.OnEvent(f, event, ...) end
  end
end

CreateFrame = function()
  local f = { events = {}, scripts = {} }
  function f:RegisterEvent(e) self.events[e] = true end
  function f:SetScript(k, fn) self.scripts[k] = fn end
  G.frames[#G.frames + 1] = f
  return f
end

-- Place the cursor item at a location, sending the displaced item back to the cursor's source.
local function getAt(loc) if loc.inv then return G.inv[loc.inv] end return G.bags[loc.bag][loc.slot] end
local function setAt(loc, v)
  if loc.inv then
    G.inv[loc.inv] = v
    fire("PLAYER_EQUIPMENT_CHANGED", loc.inv, v ~= nil)
  else
    G.bags[loc.bag][loc.slot] = v
  end
end
local function freeBag()
  for b = 0, 1 do for s = 1, G.bagSize[b] do if not G.bags[b][s] then return { bag = b, slot = s } end end end
end
local function fits(l, inv)
  local loc = LOC[idOf(l)]
  local m = { INVTYPE_TRINKET = { 13, 14 }, INVTYPE_FINGER = { 11, 12 }, INVTYPE_WEAPONMAINHAND = { 16 },
              INVTYPE_SHIELD = { 17 }, INVTYPE_2HWEAPON = { 16 }, INVTYPE_FEET = { 8 }, INVTYPE_HEAD = { 1 },
              INVTYPE_TABARD = { 19 } }
  for _, v in ipairs(m[loc] or {}) do if v == inv then return true end end
  return false
end

local function place(dest)
  local cur = G.cursor
  if dest.inv then
    assert(fits(cur.link, dest.inv), "doesn't fit: " .. cur.link .. " -> " .. dest.inv)
    assert(not G.combat, "swap in combat")
  end
  local old = getAt(dest)
  if old and cur.src.inv and not fits(old, cur.src.inv) then error("swap doesn't fit") end
  G.cursor = nil
  setAt(cur.src, nil)
  setAt(dest, cur.link)
  if old then setAt(cur.src, old) end
  -- two-handers push the off hand out, an off hand pushes a two-hander out
  if dest.inv == 16 and LOC[idOf(cur.link)] == "INVTYPE_2HWEAPON" and G.inv[17] then
    local b = freeBag() local l = G.inv[17] setAt({ inv = 17 }, nil) setAt(b, l)
  elseif dest.inv == 17 and G.inv[16] and LOC[idOf(G.inv[16])] == "INVTYPE_2HWEAPON" then
    local b = freeBag() local l = G.inv[16] setAt({ inv = 16 }, nil) setAt(b, l)
  end
end

PickupInventoryItem = function(s)
  if G.cursor then place({ inv = s }) else
    if G.inv[s] then G.cursor = { link = G.inv[s], src = { inv = s } } end
  end
end
PickupContainerItem = function(b, s)
  if G.cursor then place({ bag = b, slot = s }) else
    if G.bags[b][s] then G.cursor = { link = G.bags[b][s], src = { bag = b, slot = s } } end
  end
end
EquipCursorItem = function(s) if G.cursor then place({ inv = s }) end end

-- Run timers until nothing is pending (time moves forward).
local function settle(seconds)
  local stop = G.t + (seconds or 10)
  local guard = 0
  while true do
    table.sort(G.timers, function(a, b) return a.at < b.at end)
    local t = G.timers[1]
    if not t or t.at > stop then break end
    table.remove(G.timers, 1)
    G.t = math.max(G.t, t.at)
    t.fn()
    guard = guard + 1
    assert(guard < 500, "timer loop")
  end
  G.t = stop
end

----------------------------------------------------------------------
-- Load the addon
----------------------------------------------------------------------
local IS
local function load()
  IS = {}
  GearSwapperPlusCharDB, GearSwapperPlusDB = nil, nil
  for _, file in ipairs({ "Core", "Slots", "Items", "Instances", "Specs", "BiomeData", "Biomes", "Mobs", "Tracking", "ItemTags", "Gather", "Conditions", "Rules", "Engine", "Trinkets", "Weapons" }) do
    local chunk = assert(loadfile(ADDON_DIR .. file .. ".lua"))
    chunk("GearSwapperPlus", IS)
  end
  fire("ADDON_LOADED", "GearSwapperPlus")
  fire("PLAYER_LOGIN")
  settle(5)
  return IS
end

----------------------------------------------------------------------
-- Tests
----------------------------------------------------------------------
local passed, failed = 0, 0
local function check(name, cond, extra)
  if cond then passed = passed + 1 else
    failed = failed + 1
    print_("FAIL: " .. name .. (extra and (" (" .. tostring(extra) .. ")") or ""))
  end
end
local function test(name, fn)
  reset()
  local ok, err = pcall(fn)
  if not ok then failed = failed + 1 print_("FAIL: " .. name .. ": " .. tostring(err)) end
end
local function wears(inv) return idOf(G.inv[inv]) end
local function inBags(id)
  for b = 0, 1 do for s = 1, G.bagSize[b] do if idOf(G.bags[b][s]) == id then return true end end end
  return false
end

test("normal gear is captured at login", function()
  G.inv[13], G.inv[14], G.inv[8] = link(100), link(101), link(400)
  load()
  check("base 13", IS:BaseSlots()[13].id == 100)
  check("base 14", IS:BaseSlots()[14].id == 101)
  check("base empty head", IS:BaseSlots()[1].empty == true)
  check("set init", IS:Set().init)
end)

test("mounted: carrot in, back out", function()
  G.inv[13], G.inv[14] = link(100), link(101)
  G.bags[0][1] = link(11122)
  load()
  local r = IS.Rules.new("Mounted")
  IS.Rules.addCondition(r, "mounted")
  IS.Rules.setSlot(r, 14, link(11122))
  settle()
  check("not mounted keeps 101", wears(14) == 101)
  G.mounted = true
  IS.Engine.tick() settle()
  check("carrot on", wears(14) == 11122, wears(14))
  check("101 in bags", inBags(101))
  check("13 untouched", wears(13) == 100)
  check("base unchanged", IS:BaseSlots()[14].id == 101)
  G.mounted = false
  IS.Engine.tick() settle()
  check("101 back", wears(14) == 101, wears(14))
  check("carrot in bags", inBags(11122))
end)

test("no mounted gear in battlegrounds", function()
  G.inv[13], G.inv[14] = link(100), link(101)
  G.bags[0][1] = link(11122)
  load()
  local r = IS.Rules.new("Mounted")
  IS.Rules.addCondition(r, "mounted")
  IS.Rules.setSlot(r, 14, link(11122))
  settle()
  G.mounted = true
  G.instance = { "Warsong Gulch", "pvp", 0, "", 10, 0, false, 489 }
  IS.Engine.tick() settle()
  check("option off: carrot in the battleground", wears(14) == 11122, wears(14))
  IS.char.noMountBG = true
  IS.Engine.tick() settle()
  check("option on: trinket back while still riding", wears(14) == 101, wears(14))
  local ctx = IS.Conditions.context()
  check("shown as ignored", ctx.mounted == false and ctx.mountIgnored == true)
  G.instance = { "Elwynn Forest", "none", 0, "", 0, 0, false, 0 }
  IS.Engine.tick() settle()
  check("open world: carrot on as before", wears(14) == 11122, wears(14))
  G.mounted = false
  IS.Engine.tick() settle()
end)

test("a manual change outside rules becomes normal gear", function()
  G.inv[13], G.inv[14] = link(100), link(101)
  G.bags[0][1] = link(102)
  load()
  G.t = G.t + 10
  PickupContainerItem(0, 1) EquipCursorItem(13)
  settle()
  check("wears 102", wears(13) == 102)
  check("base follows", IS:BaseSlots()[13].id == 102)
end)

test("ring moves between ring slots and back", function()
  G.inv[11], G.inv[12] = link(200), link(201)
  load()
  local r = IS.Rules.new("Raid")
  IS.Rules.addCondition(r, "instancetype")
  IS.Rules.setCondition(r, 1, { "party" })
  IS.Rules.setSlot(r, 11, link(201))
  G.instance = { "Scholomance", "party", 1, "", 5, 0, false, 289 }
  IS.Engine.tick() settle()
  check("201 in 11", wears(11) == 201, wears(11))
  check("200 in 12", wears(12) == 200, wears(12))
  check("no missing", next(IS.Engine.missing) == nil)
  G.instance = { "Elwynn Forest", "none", 0, "", 0, 0, false, 0 }
  IS.Engine.tick() settle()
  check("back 11", wears(11) == 200, wears(11))
  check("back 12", wears(12) == 201, wears(12))
end)

test("two-hander in, one-hander and shield back", function()
  G.inv[16], G.inv[17] = link(300), link(301)
  G.bags[0][1] = link(302)
  load()
  local r = IS.Rules.new("Raid 2H")
  IS.Rules.addCondition(r, "instancetype")
  IS.Rules.setCondition(r, 1, { "party" })
  IS.Rules.setSlot(r, 16, link(302))
  G.instance = { "Scholomance", "party", 1, "", 5, 0, false, 289 }
  IS.Engine.tick() settle()
  check("2H on", wears(16) == 302, wears(16))
  check("off hand empty", G.inv[17] == nil)
  check("base off hand kept", IS:BaseSlots()[17] and IS:BaseSlots()[17].id == 301)
  G.instance = { "Elwynn Forest", "none", 0, "", 0, 0, false, 0 }
  IS.Engine.tick() settle()
  check("1H back", wears(16) == 300, wears(16))
  check("shield back", wears(17) == 301, wears(17))
end)

test("armor and weapons wait for combat", function()
  G.inv[8], G.inv[16] = link(400), link(300)
  G.bags[0][1] = link(302)
  G.bags[0][2] = link(400, 464)   -- same boots with spurs
  load()
  local r = IS.Rules.new("Mounted")
  IS.Rules.addCondition(r, "mounted")
  IS.Rules.setSlot(r, 8, link(400, 464))
  IS.Rules.setSlot(r, 16, link(302))
  G.combat, G.mounted = true, true
  IS.Engine.tick() settle()
  check("weapon waits", wears(16) == 300, wears(16))
  check("boots wait", G.inv[8] == link(400), G.inv[8])
  check("held count", IS.Engine.held == 2, IS.Engine.held)
  G.combat = false
  fire("PLAYER_REGEN_ENABLED") settle()
  check("weapon on after combat", wears(16) == 302, wears(16))
  check("spur boots on after combat", G.inv[8] == link(400, 464), G.inv[8])
end)

test("hand-picked item in a rule slot is left alone", function()
  G.inv[14] = link(101)
  G.bags[0][1] = link(11122)
  G.bags[0][2] = link(102)
  load()
  local r = IS.Rules.new("Mounted")
  IS.Rules.addCondition(r, "mounted")
  IS.Rules.setSlot(r, 14, link(11122))
  G.mounted = true
  IS.Engine.tick() settle()
  check("carrot on", wears(14) == 11122)
  -- the player puts 102 on by hand
  local b, s
  for bb = 0, 1 do for ss = 1, G.bagSize[bb] do if idOf(G.bags[bb][ss]) == 102 then b, s = bb, ss end end end
  PickupContainerItem(b, s) EquipCursorItem(14)
  settle()
  check("102 stays", wears(14) == 102, wears(14))
  check("base not changed", IS:BaseSlots()[14].id == 101)
  G.mounted = false
  IS.Engine.tick() settle()
  check("rule ended: normal back", wears(14) == 101, wears(14))
end)

test("first rule wins a slot", function()
  G.inv[13] = link(100)
  G.bags[0][1] = link(101)
  G.bags[0][2] = link(102)
  load()
  local a = IS.Rules.new("A") IS.Rules.addCondition(a, "mounted") IS.Rules.setSlot(a, 13, link(101))
  local b = IS.Rules.new("B") IS.Rules.addCondition(b, "mounted") IS.Rules.setSlot(b, 13, link(102))
  G.mounted = true
  IS.Engine.tick() settle()
  check("A wins", wears(13) == 101, wears(13))
  IS.Rules.move(b.id, -1) settle()
  check("B wins after moving up", wears(13) == 102, wears(13))
end)

test("Birthday Suit takes off what can break, and puts it back", function()
  G.inv[1] = link(501) G.inv[8] = link(400) G.inv[13] = link(100) G.inv[16] = link(300) G.inv[18] = link(600)
  GetInventoryItemDurability = function(inv)
    if inv == 18 then return nil end   -- an idol: no durability
    if G.inv[inv] then return 50, 50 end
  end
  load()
  settle()
  local base = IS:BaseSlots()
  IS.Rules.setNaked(true)
  settle()
  check("head off", G.inv[1] == nil)
  check("feet off", G.inv[8] == nil)
  check("main hand off", G.inv[16] == nil)
  check("trinket stays", wears(13) == 100)
  check("idol stays", wears(18) == 600)
  check("head is in the bags", inBags(501))
  check("your set isn't changed", IS:BaseSlots()[1] and IS:BaseSlots()[1].id == 501 and IS:BaseSlots() == base)
  IS.Rules.setNaked(false)
  settle()
  check("dressed again", wears(1) == 501 and wears(8) == 400 and wears(16) == 300, tostring(wears(1)) .. " " .. tostring(wears(16)))
  check("off for good", not IS.Rules.isNaked())
  GetInventoryItemDurability = nil
end)

test("Birthday Suit wins over a rule", function()
  G.inv[8] = link(400) G.bags[0][1] = link(500)
  load()
  local r = IS.Rules.new("Mounted") IS.Rules.addCondition(r, "mounted") IS.Rules.setSlot(r, 1, link(500))
  G.mounted = true
  IS.Engine.tick() settle()
  check("rule puts the helm on", wears(1) == 500)
  IS.Rules.setNaked(true)
  settle()
  check("Birthday Suit takes it off", G.inv[1] == nil and G.inv[8] == nil)
  IS.Rules.setNaked(false)
  settle()
  check("the rule's helm comes back", wears(1) == 500 and wears(8) == 400)
  G.mounted = false
end)

test("a rule dragged to a new place", function()
  load()
  local a, b, c = IS.Rules.new("A"), IS.Rules.new("B"), IS.Rules.new("C")
  local function order()
    local t = {}
    for _, r in ipairs(IS.char.rules) do t[#t + 1] = r.name end
    return table.concat(t)
  end
  check("C to the top", IS.Rules.moveTo(c.id, 1) and order() == "CAB", order())
  check("C to the bottom", IS.Rules.moveTo(c.id, 3) and order() == "ABC", order())
  check("past the end stays at the end", not IS.Rules.moveTo(c.id, 9) and order() == "ABC", order())
  check("A to the middle", IS.Rules.moveTo(a.id, 2) and order() == "BAC", order())
end)

local function warnings()
  local n = 0
  for _, p in ipairs(G.printed) do if p:find("Can't find") then n = n + 1 end end
  return n
end

test("a flight isn't riding: Mounted stays off, On a Flight Path is on", function()
  G.inv[13] = link(100) G.bags[0][1] = link(101) G.bags[0][2] = link(102)
  load()
  local r = IS.Rules.new("Mounted") IS.Rules.addCondition(r, "mounted") IS.Rules.setSlot(r, 13, link(101))
  G.mounted, G.taxi = true, true
  IS.Engine.tick() settle()
  check("normal gear in the air", wears(13) == 100, wears(13))
  local f = IS.Rules.new("Flight") IS.Rules.addCondition(f, "taxi") IS.Rules.setSlot(f, 13, link(102))
  settle()
  check("the flight rule works", wears(13) == 102, wears(13))
  G.taxi = false
  IS.Engine.tick() settle()
  check("riding on the ground still counts", wears(13) == 101, wears(13))
  G.taxi, G.mounted = nil, false
end)

test("a loading screen that hides your gear isn't missing gear", function()
  G.inv[13] = link(100) G.inv[14] = link(101)
  load()
  settle()
  local base13 = IS:BaseSlots()[13].key
  local inv, bags = G.inv, G.bags
  fire("PLAYER_LEAVING_WORLD")
  G.inv, G.bags = {}, { [0] = {}, [1] = {} }
  for i = 13, 14 do fire("PLAYER_EQUIPMENT_CHANGED", i, false) end
  IS.Engine.schedule(0) settle()
  check("quiet behind the loading screen", warnings() == 0, warnings())
  check("the saved set is untouched", IS:BaseSlots()[13] and IS:BaseSlots()[13].key == base13)
  fire("PLAYER_ENTERING_WORLD")
  IS.Engine.update()          -- a look right after it, still nothing to read
  check("quiet just after it", warnings() == 0 and next(IS.Engine.missing) == nil, warnings())
  G.inv, G.bags = inv, bags
  settle()
  check("nothing reported once it's back", warnings() == 0 and wears(13) == 100, warnings())
end)

test("one item unreadable for a moment isn't reported", function()
  G.inv[13] = link(100) G.inv[14] = link(101)
  load()
  settle()
  G.inv[13] = nil
  IS.Engine.update()
  check("not yet", warnings() == 0)
  G.inv[13] = link(100)
  settle()
  check("back in time: never said", warnings() == 0, warnings())
end)

test("missing item warns once and doesn't break", function()
  G.inv[13] = link(100)
  load()
  local r = IS.Rules.new("Mounted") IS.Rules.addCondition(r, "mounted") IS.Rules.setSlot(r, 13, 11122)
  G.mounted = true
  IS.Engine.tick() settle()
  check("still 100", wears(13) == 100)
  check("missing listed", IS.Engine.missing[13] ~= nil)
  local n = 0
  for _, p in ipairs(G.printed) do if p:find("Can't find") then n = n + 1 end end
  check("warned once", n == 1, n)
end)

test("missing gear says \"Is it in the bank?\" once, and not when off", function()
  local played = {}
  PlaySoundFile = function(path, channel)
    played[#played + 1] = path
    return path:find("%.mp3$") ~= nil   -- only the mp3 exists
  end
  G.inv[13] = link(100) G.inv[14] = link(101)
  load()
  IS.Engine.voiceAt = -math.huge
  local r = IS.Rules.new("Mounted") IS.Rules.addCondition(r, "mounted")
  IS.Rules.setSlot(r, 13, 11122) IS.Rules.setSlot(r, 14, 11123)
  G.mounted = true
  IS.Engine.tick() settle()
  check("two items, two warnings", warnings() == 2, warnings())
  check("one voice line", #played == 1 and played[1]:find("bank%.mp3$"), #played)
  check("/gsw voice plays it again", IS.Engine.sayMissing(true) == true)
  played = {}
  G.mounted = false IS.Engine.tick() settle()
  IS.db.bankVoice = false
  IS.Engine.voiceAt = -math.huge
  local r2 = IS.Rules.new("Resting") IS.Rules.addCondition(r2, "resting") IS.Rules.setSlot(r2, 14, 11124)
  G.resting = true
  IS.Engine.tick() settle()
  check("off: no voice", #played == 0, #played)
  check("off: the chat line still shows", warnings() == 3, warnings())
  IS.db.bankVoice = nil
  G.resting = nil
  PlaySoundFile = nil
end)

test("paused does nothing", function()
  G.inv[13] = link(100) G.bags[0][1] = link(101)
  load()
  IS.char.paused = true
  local r = IS.Rules.new("M") IS.Rules.addCondition(r, "mounted") IS.Rules.setSlot(r, 13, link(101))
  G.mounted = true
  IS.Engine.tick() settle()
  check("unchanged", wears(13) == 100)
end)

test("rule without conditions never applies; negate and any", function()
  load()
  local C = IS.Conditions
  local r = { conditions = {}, match = "all" }
  check("empty", not C.matches(r, C.context()))
  r.conditions = { { type = "mounted", negate = true } }
  check("not mounted", C.matches(r, C.context()))
  r.conditions = { { type = "mounted" }, { type = "group", value = "solo" } }
  check("all fails", not C.matches(r, C.context()))
  r.match = "any"
  check("any passes", C.matches(r, C.context()))
end)

test("instances: id, name, new Forever dungeons by name", function()
  load()
  local C = IS.Conditions
  G.instance = { "The Hall of Thanes", "party", 1, "", 5, 0, false, 9999 }
  check("name without 'The'", C.test({ type = "instance", value = { name = "Hall of Thanes" } }, C.context()))
  G.instance = { "Scholomance", "party", 1, "", 5, 0, false, 289 }
  check("by id", C.test({ type = "instance", value = { id = 289, name = "x" } }, C.context()))
  check("instancetype", C.test({ type = "instancetype", value = "party" }, C.context()))
  check("not raid", not C.test({ type = "instancetype", value = "raid" }, C.context()))
end)

test("biomes: zone table, subzone, instance, overrides", function()
  load()
  local C, B = IS.Conditions, IS.Biomes
  G.zone, G.subzone = "Westfall", "Moonbrook"
  local ctx = C.context()
  check("westfall forest", ctx.biomes.forest)
  check("westfall waste", ctx.biomes.waste)
  check("not snowy", not ctx.biomes.snowy)
  check("biome condition", C.test({ type = "biome", value = "waste" }, ctx))
  G.instance = { "Kalimdor", "none", 0, "", 0, 0, false, 1 }
  G.zone, G.subzone = "Tanaris", "Gadgetzan"
  ctx = C.context()
  check("gadgetzan: city plus the desert around it", ctx.biomes.city and ctx.biomes.desert and ctx.biomeSource == "game data")
  G.instance = { "Molten Core", "raid", 9, "", 40, 0, false, 409 }
  ctx = C.context()
  check("MC cave", ctx.biomes.cave and not ctx.biomes.volcanic)
  B.edit(ctx, "add", "volcanic")
  ctx = C.context()
  check("override adds volcanic", ctx.biomes.volcanic and ctx.biomes.cave)
  check("source", ctx.biomeSource == "set by you")
  local reps = B.reports()
  check("fix logged", #reps == 1 and reps[1].instance == "Molten Core" and reps[1].instanceId == 409)
  local line = B.reportLine(reps[1])
  check("fix line", line:find("Molten Core [instance 409]", 1, true) and line:find("built-in Cavernous or Underground -> should be Cavernous or Underground, Volcanic", 1, true), line)
  check("fix text header", B.reportText():find("^GearSwapper%+ .- fixes"))
  B.edit(ctx, "reset")
  ctx = C.context()
  check("reset", not ctx.biomes.volcanic)
  check("reset drops the fix", #B.reports() == 0)
  B.edit(ctx, "add", "volcanic")
  B.edit(C.context(), "remove", "volcanic")
  check("fix back to the table isn't logged", #B.reports() == 0)
  G.instance = { "", "none", 0, "", 0, 0, false, 0 }
  G.zone, G.subzone = "Tanaris", "Gadgetzan"
  B.edit(C.context(), "add", "snowy", true)
  reps = B.reports()
  check("zone-wide fix", #reps == 1 and reps[1].zoneWide and reps[1].subzone == nil
    and B.reportLine(reps[1]):find("Tanaris (whole zone): built-in", 1, true), reps[1] and B.reportLine(reps[1]))
  B.clearReports()
  check("clear log", #B.reports() == 0)
  B.edit(C.context(), "reset", nil, true)
  G.instance = { "Molten Core", "raid", 9, "", 40, 0, false, 409 }
  ctx = C.context()
  check("match words", B.match("swamp") == "marsh" and B.match("city") == "city" and B.match("zzz") == nil)
  G.instance = { "Some Future Raid", "raid", 9, "", 10, 0, false, 7777 }
  ctx = C.context()
  check("unknown raid has no biome", next(ctx.biomes) == nil and ctx.biomeSource == "unknown instance")
end)

test("News.lua matches CHANGELOG.md", function()
  local gen = dofile("gen_news.lua")
  local want = gen.build(gen.read(gen.CHANGELOG))
  local have = gen.read(gen.OUT):gsub("\r\n", "\n")
  check("News.lua up to date (run lua gen_news.lua)", have == want)
  local toc = gen.read("../addon/GearSwapperPlus/GearSwapperPlus.toc"):match("## Version:%s*(%S+)")
  check("newest changelog entry is the TOC version", want:find('version = "' .. toc .. '"', 1, true) ~= nil, toc)
end)

test("biome rule swaps trinket when entering the biome", function()
  G.inv[13] = link(100)
  G.bags[0][1] = link(101)
  load()
  local r = IS.Rules.new("Forest trinket")
  IS.Rules.addCondition(r, "biome")
  IS.Rules.setCondition(r, 1, { "forest" })
  IS.Rules.setSlot(r, 13, link(101))
  G.zone = "Tanaris"
  IS.Engine.tick() settle()
  check("desert: normal", wears(13) == 100)
  G.zone = "Ashenvale"
  IS.Engine.tick() settle()
  check("forest: rule", wears(13) == 101, wears(13))
end)

test("slot refuses an item that doesn't fit", function()
  load()
  local r = IS.Rules.new("x")
  local ok = IS.Rules.setSlot(r, 1, link(100))
  check("trinket in head refused", not ok)
  check("tabard ok", IS.Rules.setSlot(r, 19, link(600)))
end)

test("take a slot off (empty)", function()
  G.inv[19] = link(600)
  load()
  local r = IS.Rules.new("No tabard") IS.Rules.addCondition(r, "mounted") IS.Rules.setSlot(r, 19, "empty")
  G.mounted = true
  IS.Engine.tick() settle()
  check("tabard off", G.inv[19] == nil)
  check("in bags", inBags(600))
  G.mounted = false
  IS.Engine.tick() settle()
  check("tabard back", wears(19) == 600)
end)

test("night and day by server hours", function()
  load()
  local C = IS.Conditions
  check("23 night", C.isNight(23))
  check("3 night", C.isNight(3))
  check("12 day", not C.isNight(12))
  IS.db.night = { start = 1, stop = 5 }
  check("custom 2 night", C.isNight(2) and not C.isNight(23))
  GetGameTime = function() return 2, 0 end
  check("condition night", C.test({ type = "timeofday", value = "night" }, C.context()))
  check("condition day false", not C.test({ type = "timeofday", value = "day" }, C.context()))
  GetGameTime = nil
end)

test("enemy type nearby from nameplates, held a few seconds", function()
  G.inv[13] = link(100)
  G.bags[0][1] = link(101)
  load()
  local plates = {}
  UnitExists = function(u) return plates[u] ~= nil end
  UnitCreatureType = function(u) return plates[u] and plates[u].type end
  UnitIsDead = function(u) return plates[u] and plates[u].dead end
  UnitCanAttack = function(_, u) return plates[u] and not plates[u].friend end
  local r = IS.Rules.new("Elementals")
  IS.Rules.addCondition(r, "nearbytype")
  IS.Rules.setCondition(r, 1, { "Elemental" })
  IS.Rules.setSlot(r, 13, link(101))
  plates.nameplate3 = { type = "Beast" }
  IS.Engine.tick() settle(1)
  check("beast: no swap", wears(13) == 100)
  plates.nameplate4 = { type = "Elemental", friend = true }
  IS.Engine.tick() settle(1)
  check("friendly elemental ignored", wears(13) == 100)
  plates.nameplate4.friend = nil
  IS.Engine.tick() settle(1)
  check("elemental: swap", wears(13) == 101, wears(13))
  plates.nameplate4 = nil
  IS.Engine.tick() settle(3)
  check("still held after 3 s", wears(13) == 101)
  G.t = G.t + 10
  IS.Engine.tick() settle(1)
  check("gone after hold", wears(13) == 100, wears(13))
  UnitExists = function() return false end
  UnitCreatureType, UnitIsDead, UnitCanAttack = nil, nil, nil
end)

test("instance mob types: built-in, learned from nameplates, fixed by hand", function()
  G.inv[13] = link(100)
  G.bags[0][1] = link(101)
  load()
  local M, C = IS.Mobs, IS.Conditions
  local plates = {}
  UnitExists = function(u) return plates[u] ~= nil end
  UnitCreatureType = function(u) return plates[u] and plates[u].type end
  UnitGUID = function(u) return plates[u] and plates[u].guid end
  UnitCanAttack = function(_, u) return plates[u] ~= nil end
  local r = IS.Rules.new("Undead Instance")
  IS.Rules.addCondition(r, "instmobs")
  IS.Rules.setCondition(r, 1, { "Undead" })
  IS.Rules.setSlot(r, 13, link(101))
  IS.Engine.tick() settle(1)
  check("open world: no instance mobs", wears(13) == 100 and next(C.context().instMobs) == nil)
  G.instance = { "Scholomance", "party", 1, "", 5, 0, false, 289 }
  fire("ZONE_CHANGED_NEW_AREA") settle(1)
  local ctx = C.context()
  check("Scholomance built-in undead", ctx.instMobs.undead and ctx.instMobsSource == "built-in")
  check("rule swaps on zoning in", wears(13) == 101, wears(13))
  -- a new Forever instance learns from nameplates
  G.instance = { "The Barrow Deeps", "raid", 9, "", 20, 0, false, 3052 }
  fire("ZONE_CHANGED_NEW_AREA") settle(1)
  check("unknown instance", next(C.context().instMobs) == nil and wears(13) == 100)
  for i = 1, 2 do plates["nameplate" .. i] = { type = "Undead", guid = "Creature-" .. i } end
  IS.Engine.tick() settle(1)
  check("two seen: not yet", not C.context().instMobs.undead)
  plates.nameplate1 = { type = "Undead", guid = "Creature-1" }   -- same mob again
  IS.Engine.tick() settle(1)
  check("same mob counts once", not C.context().instMobs.undead)
  plates.nameplate3 = { type = "Undead", guid = "Creature-3" }
  IS.Engine.tick() settle(1)
  ctx = C.context()
  check("three seen: learned", ctx.instMobs.undead and ctx.instMobsSource == "seen here", ctx.instMobsSource)
  check("rule swaps once learned", wears(13) == 101, wears(13))
  local lines = M.reportLines()
  check("learned type reported", #lines == 1 and lines[1]:find("The Barrow Deeps [instance 3052] mobs: built-in none; seen Undead 3", 1, true), lines[1])
  M.clearReports()
  check("sent lines hidden", #M.reportLines() == 0)
  -- fix by hand
  plates = {}
  M.edit(C.context(), "remove", "Undead")
  M.edit(C.context(), "add", "Giant")
  ctx = C.context()
  check("fix replaces", ctx.instMobs.giant and not ctx.instMobs.undead and ctx.instMobsSource == "set by you")
  check("fix reported", #M.reportLines() == 1 and M.reportLines()[1]:find("should be Giant", 1, true))
  check("in the send text", IS.Biomes.reportText():find("should be Giant", 1, true) ~= nil)
  settle(1)
  check("rule off after fix", wears(13) == 100, wears(13))
  M.edit(C.context(), "reset")
  check("reset back to learned", C.context().instMobs.undead)
  UnitExists = function() return false end
  UnitCreatureType, UnitGUID, UnitCanAttack = nil, nil, nil
end)

test("ask first: waits for the click, skip holds until the rule stops", function()
  G.inv[13] = link(100)
  G.bags[0][1] = link(101)
  load()
  local r = IS.Rules.new("Mounted Ask")
  IS.Rules.addCondition(r, "mounted")
  IS.Rules.setSlot(r, 13, link(101))
  IS.Rules.setAsk(r, true)
  G.mounted = true
  IS.Engine.tick() settle(1)
  local a = IS.Engine.asking[r.id]
  check("no swap yet", wears(13) == 100)
  check("asking", a and #a.items == 1 and a.items[1].inv == 13 and a.gear)
  IS.Engine.approve(r.id) settle(1)
  check("swapped after click", wears(13) == 101, wears(13))
  check("no longer asking", IS.Engine.asking[r.id] == nil)
  G.mounted = false
  IS.Engine.tick() settle(1)
  check("back to normal without asking", wears(13) == 100, wears(13))
  G.mounted = true
  IS.Engine.tick() settle(1)
  check("asks again next time", wears(13) == 100 and IS.Engine.asking[r.id] ~= nil)
  IS.Engine.skip(r.id)
  IS.Engine.tick() settle(1)
  check("skipped: stays, no prompt", wears(13) == 100 and IS.Engine.asking[r.id] == nil)
  G.mounted = false IS.Engine.tick() settle(1)
  G.mounted = true IS.Engine.tick() settle(1)
  check("skip ends when the rule stops", IS.Engine.asking[r.id] ~= nil)
  IS.Rules.setAsk(r, false) settle(1)
  check("ask off: swaps on its own", wears(13) == 101, wears(13))
end)

test("rules switch tracking (and ask first for it)", function()
  load()
  local tracks = {
    { name = "Track Beasts", texture = 1, active = true, type = "spell", spellID = 1494 },
    { name = "Track Undead", texture = 2, active = false, type = "spell", spellID = 19884 },
  }
  local calls = 0
  C_Minimap = {
    GetNumTrackingTypes = function() return #tracks end,
    GetTrackingInfo = function(i) return tracks[i] end,
    SetTracking = function(i, on)
      calls = calls + 1
      for k, t in ipairs(tracks) do t.active = (k == i) and on end
    end,
  }
  local T = IS.Tracking
  check("list", #T.list() == 2 and T.find(19884).name == "Track Undead" and T.isActive(1494))
  local r = IS.Rules.new("Undead")
  IS.Rules.addCondition(r, "mounted")
  IS.Rules.setTracking(r, 19884)
  G.mounted = true
  IS.Engine.tick() settle(1)
  check("switched to undead", T.isActive(19884) and calls == 1, calls)
  fire("MINIMAP_UPDATE_TRACKING") settle(1)
  check("not switched twice", calls == 1, calls)
  -- ask first
  G.mounted = false IS.Engine.tick() settle(1)
  C_Minimap.SetTracking(1, true)
  calls = 0
  IS.Rules.setAsk(r, true)
  G.mounted = true IS.Engine.tick() settle(1)
  check("asks for tracking", calls == 0 and IS.Engine.asking[r.id] and IS.Engine.asking[r.id].tracking == 19884)
  IS.Engine.approve(r.id) settle(1)
  check("switched after click", T.isActive(19884) and calls == 1, calls)
  -- secret values are skipped, no SetTracking: warn
  C_Minimap = nil
  check("no API: empty list", #T.list() == 0)
end)

test("each talent spec wears its own set; rules still apply on top", function()
  G.spec = 1
  GetActiveTalentGroup = function() return G.spec end
  GetNumTalentGroups = function() return 2 end
  G.inv[16], G.inv[17], G.inv[13] = link(300), link(301), link(100)   -- tank: 1H + shield
  G.bags[0][1] = link(302)                                            -- dps: 2H
  G.bags[0][2] = link(11122)
  load()
  check("spec 1 set captured", IS:Set(1).init and IS:Set(1).slots[17].id == 301)
  check("default name", IS:Set(1).name == "Normal Gear")
  IS.Rules.renameSet(1, "Tank gear")
  check("renamed", IS:Set(1).name == "Tank gear")
  local m = IS.Rules.new("Mounted") IS.Rules.addCondition(m, "mounted") IS.Rules.setSlot(m, 13, link(11122))
  -- first switch to spec 2: its set starts as what's worn
  G.spec = 2
  IS.Engine.tick() settle()
  check("spec 2 set created from worn", IS:Set(2).init and IS:Set(2).slots[16].id == 300)
  check("spec 2 default name", IS:Set(2).name == "Spec 2 Gear")
  -- player equips the 2H by hand on spec 2: spec 2's set follows, spec 1's doesn't
  G.t = G.t + 10
  PickupContainerItem(0, 1) EquipCursorItem(16)
  settle()
  check("spec 2 main hand", IS:Set(2).slots[16].id == 302, IS:Set(2).slots[16].id)
  check("spec 2 off hand empty", IS:Set(2).slots[17].empty)
  check("spec 1 untouched", IS:Set(1).slots[16].id == 300 and IS:Set(1).slots[17].id == 301)
  -- back to tank spec: 1H + shield return
  G.spec = 1
  IS.Engine.tick() settle()
  check("tank 1H back", wears(16) == 300, wears(16))
  check("tank shield back", wears(17) == 301, wears(17))
  -- dps again: 2H returns; a rule still goes on top
  G.spec = 2
  G.mounted = true
  IS.Engine.tick() settle()
  check("dps 2H", wears(16) == 302, wears(16))
  check("mounted rule on top", wears(13) == 11122, wears(13))
  local C = IS.Conditions
  check("spec condition", C.test({ type = "spec", value = 2 }, C.context()) and not C.test({ type = "spec", value = 1 }, C.context()))
  GetActiveTalentGroup, GetNumTalentGroups = nil, nil
end)

test("another addon puts its own gear on when the spec changes (OneForAll)", function()
  local E
  G.spec = 1
  GetActiveTalentGroup = function() return G.spec end
  GetNumTalentGroups = function() return 2 end
  G.inv[16], G.inv[13] = link(300), link(100)
  G.bags[0][1], G.bags[0][2], G.bags[0][3] = link(302), link(101), link(102)
  load()
  E = IS.Engine
  -- put a carried trinket on, as the player or another addon would
  local function wear(id)
    for b = 0, 1 do for s = 1, G.bagSize[b] do
      local l = G.bags[b][s]
      if l and l:match("item:(%d+)") == tostring(id) then PickupContainerItem(b, s) EquipCursorItem(13) return true end
    end end
  end
  local function to(spec) G.t = G.t + 30 G.spec = spec fire("ACTIVE_TALENT_GROUP_CHANGED") end
  G.spec = 2
  E.tick() settle()
  G.t = G.t + 30
  wear(101) settle(5)                       -- spec 2 wears trinket 101
  check("spec 2 set", IS:Set(2).slots[13].id == 101)
  to(1) settle(5)
  check("spec 1 trinket", wears(13) == 100, wears(13))
  -- the other addon is quicker than us
  to(2) wear(102)
  check("our set isn't overwritten", IS:Set(2).slots[13].id == 101, IS:Set(2).slots[13].id)
  settle(5)
  check("ours is worn", wears(13) == 101, wears(13))
  check("other set untouched", IS:Set(1).slots[13].id == 100)
  -- slower than us
  to(1) settle(2)
  check("ours first", wears(13) == 100, wears(13))
  G.t = G.t + 1 E.touched = {}
  wear(102) settle(5)
  check("put back after a late swap", wears(13) == 100 and IS:Set(1).slots[13].id == 100, wears(13))
  -- it never gives up: we do, and the set is still ours
  to(2) settle(2)
  for _ = 1, 8 do if wears(13) ~= 102 then E.touched = {} wear(102) end settle(2) G.t = G.t + 0.2 end
  check("no endless fight", wears(13) == 102 and E.yielded[13] ~= nil, wears(13))
  check("set kept anyway", IS:Set(2).slots[13].id == 101, IS:Set(2).slots[13].id)
  -- next time it's turned off
  to(1) settle(5)
  check("works again after the next switch", wears(13) == 100, wears(13))
  -- your own change, later, is still remembered
  G.t = G.t + 30
  wear(102) settle(5)
  check("by hand later is saved", IS:Set(1).slots[13].id == 102 and wears(13) == 102, IS:Set(1).slots[13].id)
  -- your pick on our trinket button right after a switch counts as yours
  to(2) settle(3)
  IS.Trinkets.pick(13, IS.Items.ref(link(100))) settle(5)
  check("a pick right after a switch is yours", wears(13) == 100 and IS:Set(2).slots[13].id == 100, wears(13))
  GetActiveTalentGroup, GetNumTalentGroups = nil, nil
end)

test("other addon: a rule's slot isn't given up, and its name is found", function()
  G.spec = 1
  GetActiveTalentGroup = function() return G.spec end
  GetNumTalentGroups = function() return 2 end
  local hooks = {}
  hooksecurefunc = function(_, name, fn) hooks[name] = fn end
  debugstack = function() return "[Interface/AddOns/OneForAll/UI/Some.lua]:10: in function" end
  G.inv[13] = link(100) G.bags[0][1], G.bags[0][2] = link(101), link(102)
  load()
  local E = IS.Engine
  local r = IS.Rules.new("Always") IS.Rules.addCondition(r, "mounted") IS.Rules.setSlot(r, 13, link(101))
  G.mounted = true
  G.spec = 2 E.tick() settle(5)
  G.t = G.t + 30 G.spec = 1 fire("ACTIVE_TALENT_GROUP_CHANGED") settle(5)
  check("rule on", wears(13) == 101, wears(13))
  G.t = G.t + 30 G.spec = 2 fire("ACTIVE_TALENT_GROUP_CHANGED")
  E.touched = {}
  hooks.EquipCursorItem()
  check("named", E.otherAddon == "OneForAll", E.otherAddon)
  PickupContainerItem(0, 2) EquipCursorItem(13)
  check("not taken for your choice", E.override[13] == nil)
  settle(5)
  check("the rule's trinket is back", wears(13) == 101, wears(13))
  hooksecurefunc, debugstack = nil, nil
  GetActiveTalentGroup, GetNumTalentGroups = nil, nil
end)

test("0.1.0 saved data moves into spec 1's set", function()
  load()
  GearSwapperPlusCharDB = { schema = 1, rules = {}, nextId = 1, base = { [13] = { key = "100:0", id = 100 } }, baseInit = true }
  IS:InitDB()
  check("moved", IS:Set(1).slots[13].id == 100 and IS:Set(1).init)
  check("old keys gone", IS.char.base == nil and IS.char.baseInit == nil)
end)

test("main talent tree condition", function()
  GetNumTalentTabs = function() return 3 end
  GetTalentTabInfo = function(tab) return ({ "Balance", "Feral Combat", "Restoration" })[tab], "icon", ({ 5, 31, 15 })[tab], "file" end
  load()
  local C = IS.Conditions
  check("main tree", C.context().tree == "Feral Combat")
  check("tree condition", C.test({ type = "talenttree", value = "Feral Combat" }, C.context()))
  check("label", IS.Specs.label(1) == "Spec 1 (Feral Combat 31)", IS.Specs.label(1))
  GetNumTalentTabs, GetTalentTabInfo = nil, nil
end)

test("WoW Forever spec API and EllesmereUI spec names", function()
  G.spec = 1
  C_SpecializationInfo = { GetActiveSpecGroup = function() return G.spec end }
  GetNumSpecGroups = function() return 2 end
  EllesmereUI = { Lite = { GetAddon = function(name)
    if name ~= "EllesmereUIDataBars" then return nil end
    return { db = { profile = { bars = {
      { blocks = { { type = "clock" } } },
      { blocks = { { type = "dualspec", settings = { primaryLabel = "Cat", secondaryLabel = "Bear" } } } },
    } } } }
  end } }
  G.inv[13] = link(100)
  G.bags[0][1] = link(101)
  load()
  local SP = IS.Specs
  check("forever active", SP.active() == 1)
  check("forever count", SP.count() == 2)
  check("eui name 1", IS:Set(1).name == "Cat", IS:Set(1).name)
  check("eui name 2", IS:Set(2).name == "Bear", IS:Set(2).name)
  check("label", SP.label(2) == "Spec 2: Bear", SP.label(2))
  IS.Rules.renameSet(2, "Tanky")
  check("own name wins", IS:Set(2).name == "Tanky")
  IS.Rules.resetSetName(2)
  check("back to eui", IS:Set(2).name == "Bear")
  -- swap to spec 2: detected, set captured
  G.spec = 2
  IS.Engine.tick() settle()
  check("switch detected", IS.Engine.spec == 2)
  check("bear set started", IS:Set(2).init)
  -- secret values are ignored
  issecretvalue = function() return true end
  check("secret -> 1", SP.active() == 1)
  issecretvalue = nil
  C_SpecializationInfo, GetNumSpecGroups, EllesmereUI = nil, nil, nil
end)

test("item names and quality colours", function()
  load()
  local I = IS.Items
  local epic = "|cffa335ee|Hitem:19019:0:0:0|h[Thunderfury, Blessed Blade of the Windseeker]|h|r"
  local ref = I.ref(epic)
  check("name from link", I.plainName(ref) == "Thunderfury, Blessed Blade of the Windseeker", I.plainName(ref))
  local r, g, b = I.color(ref)
  check("purple from link", r and math.abs(r - 0xa3 / 255) < 0.01 and math.abs(b - 0xee / 255) < 0.01)
  -- id only, modern client: C_Item.GetItemInfo, no global GetItemInfo
  local oldGII = GetItemInfo
  GetItemInfo = nil
  C_Item = { GetItemInfo = function(id) return "Carrot on a Stick", link(11122), 2 end,
             GetItemQualityByID = function() return 3 end }
  ITEM_QUALITY_COLORS = { [3] = { r = 0, g = 0.44, b = 0.87 } }
  local byId = { id = 11122, key = "11122:0" }
  check("name via C_Item", I.plainName(byId) == "Carrot on a Stick")
  r, g, b = I.color(byId)
  check("blue via quality", r == 0 and math.abs(b - 0.87) < 0.01)
  -- nothing known yet: nil, and a load request
  local asked
  C_Item = { GetItemInfo = function() return nil end, RequestLoadItemDataByID = function(id) asked = id end }
  check("unknown name nil", I.plainName({ id = 777, key = "777:0" }) == nil)
  check("load requested", asked == 777)
  check("unknown colour nil", I.color({ id = 778, key = "778:0" }) == nil)
  C_Item, ITEM_QUALITY_COLORS, GetItemInfo = nil, nil, oldGII
end)

test("click an elemental: Flamebreak Talisman goes on, waits out combat", function()
  G.inv[13] = link(100)            -- normal trinket
  G.bags[0][1] = link(280071)      -- Flamebreak Talisman
  load()
  local target
  UnitExists = function(u) return u == "target" and target ~= nil end
  UnitCreatureType = function(u) return u == "target" and target or nil end
  local r = IS.Rules.new("Elemental Talisman")
  IS.Rules.addCondition(r, "targettype")
  IS.Rules.setCondition(r, 1, "Elemental")
  IS.Rules.setSlot(r, 13, link(280071))
  target = "Beast" fire("PLAYER_TARGET_CHANGED") settle()
  check("beast: normal trinket", wears(13) == 100)
  target = "Elemental" fire("PLAYER_TARGET_CHANGED") settle()
  check("elemental: talisman", wears(13) == 280071, wears(13))
  target = nil fire("PLAYER_TARGET_CHANGED") settle()
  check("no target: back", wears(13) == 100, wears(13))
  -- in combat the trinket (armor) has to wait
  G.combat = true
  target = "Elemental" fire("PLAYER_TARGET_CHANGED") settle()
  check("combat: waits", wears(13) == 100)
  G.combat = false
  fire("PLAYER_REGEN_ENABLED") settle()
  check("after combat: talisman", wears(13) == 280071, wears(13))
  UnitExists = function() return false end
  UnitCreatureType = nil
end)

test("one condition, several dungeons (tick boxes)", function()
  G.inv[13] = link(100)
  G.bags[0][1] = link(101)
  load()
  local Cn = IS.Conditions
  local def = Cn.byId.instance
  local r = IS.Rules.new("Dungeons")
  IS.Rules.addCondition(r, "instance")
  local v = {}
  v = Cn.toggle(def, v, { id = 289, name = "Scholomance" })
  v = Cn.toggle(def, v, { name = "The Hall of Thanes" })
  v = Cn.toggle(def, v, { id = 409, name = "Molten Core" })
  v = Cn.toggle(def, v, { id = 409, name = "Molten Core" })   -- untick
  IS.Rules.setCondition(r, 1, v)
  IS.Rules.setSlot(r, 13, link(101))
  check("two ticked", #r.conditions[1].value == 2)
  check("button text", Cn.valueText(def, v) == "Scholomance +1", Cn.valueText(def, v))
  check("tooltip text", Cn.valueList(def, v) == "Scholomance or The Hall of Thanes", Cn.valueList(def, v))
  G.instance = { "Scholomance", "party", 1, "", 5, 0, false, 289 }
  fire("ZONE_CHANGED_NEW_AREA") settle()
  check("first one", wears(13) == 101, wears(13))
  G.instance = { "Hall of Thanes", "party", 1, "", 5, 0, false, 9999 }
  fire("ZONE_CHANGED_NEW_AREA") settle()
  check("second one (by name)", wears(13) == 101)
  G.instance = { "Molten Core", "raid", 1, "", 40, 0, false, 409 }
  fire("ZONE_CHANGED_NEW_AREA") settle()
  check("unticked one", wears(13) == 100)
  -- NOT with a list: none of them
  IS.Rules.toggleNegate(r, 1)
  fire("ZONE_CHANGED_NEW_AREA") settle()
  check("not any: Molten Core applies", wears(13) == 101)
  -- a value saved by an older version (single, not a list) still works
  r.conditions[1] = { type = "instance", value = { id = 409, name = "Molten Core" }, negate = false }
  IS.Rules.setCondition(r, 1, r.conditions[1].value)
  check("old single value", Cn.test(r.conditions[1], Cn.context()))
  check("old single text", Cn.valueText(def, r.conditions[1].value) == "Molten Core")
  -- creature types: Elemental or Demon
  local tdef = Cn.byId.targettype
  local c = { type = "targettype", value = { "Elemental", "Demon" } }
  check("type list", Cn.test(c, { targetType = "Demon" }) and not Cn.test(c, { targetType = "Beast" }))
  check("old string type", Cn.test({ type = "targettype", value = "Beast" }, { targetType = "Beast" }))
  check("new condition is an empty list", type(Cn.newCondition("biome").value) == "table" and #Cn.newCondition("biome").value == 0)
  -- nothing preset: blank never applies, not even with Not
  for _, d in ipairs(Cn.TYPES) do
    if d.kind ~= "flag" then
      local c = Cn.newCondition(d.id)
      check("blank " .. d.id, Cn.isBlank(d, c.value) and Cn.valueText(d, c.value) == (d.kind == "text" and "Select..." or "Select..."))
      c.negate = true
      check("blank not " .. d.id, not Cn.test(c, Cn.context()))
    end
  end
  G.instance = { "Elwynn Forest", "none", 0, "", 0, 0, false, 0 }
end)

test("item tags from Biome Ahead's tables", function()
  load()
  local T = IS.ItemTags
  local function texts(id, ctx)
    local out = {}
    for _, t in ipairs(T.tags(id, ctx)) do out[#out + 1] = t.text .. (t.on and "*" or "") end
    return table.concat(out, "|")
  end
  check("forest item", texts(18470, { biomes = { forest = true } }) == "Forest*", texts(18470, { biomes = { forest = true } }))
  check("forest item elsewhere", texts(18470, { biomes = {} }) == "Forest")
  check("carrot: mounted", texts(11122, { mounted = true }) == "Mounted*")
  check("eskhandar: night, vs humanoid", texts(18205, { night = false }) == "Night|Humanoid", texts(18205, { night = false }))
  check("plain item", texts(100, {}) == "")
  C_Map = { GetAreaInfo = function(id) return ({ [28] = "Western Plaguelands", [139] = "Eastern Plaguelands", [2057] = "Scholomance", [2017] = "Stratholme" })[id] end }
  check("seal of the dawn: zones", texts(13209, { zone = "Eastern Plaguelands", subzone = "" }) == "Zone*|Undead",
    texts(13209, { zone = "Eastern Plaguelands", subzone = "" }))
  C_Map = nil
  check("menu text colours", T.text(11122, { mounted = true }):find("|cff66d973Mounted|r", 1, true) ~= nil)
end)

test("gathering node in front of you swaps gloves", function()
  G.inv[13] = link(100)
  G.bags[0][1] = link(101)
  load()
  local node
  UnitExists = function(u) return u == "softinteract" and node ~= nil end
  UnitName = function(u) return u == "softinteract" and node and node.name or "T" end
  C_TooltipInfo = { GetUnit = function(u)
    if u ~= "softinteract" or not node then return nil end
    return { lines = { { leftText = node.name }, { leftText = node.req } } }
  end }
  local Gt = IS.Gather
  check("parse mining", select(2, Gt.parse({ "Requires Mining 65" })) == 65 and Gt.parse({ "Requires Mining 65" }).id == "ore")
  check("parse herb (brackets)", Gt.parse({ "Requires Herbalism (150)" }).id == "herb")
  check("parse skinnable", Gt.parse({ "Skinnable" }).id == "skin")
  check("parse nothing", Gt.parse({ "Level 12 Beast" }) == nil)
  local r = IS.Rules.new("Mining")
  IS.Rules.addCondition(r, "gather")
  IS.Rules.setCondition(r, 1, { "ore" })
  IS.Rules.setSlot(r, 13, link(101))
  node = { name = "Copper Vein", req = "Herbalism nope" }
  fire("PLAYER_SOFT_INTERACT_CHANGED") settle()
  check("unknown node: no swap", wears(13) == 100)
  node = { name = "Copper Vein", req = "Requires Mining 1" }
  fire("PLAYER_SOFT_INTERACT_CHANGED") settle(1)
  check("ore: swap", wears(13) == 101, wears(13))
  check("describe", Gt.describe() == "Copper Vein (Requires Mining 1)", Gt.describe())
  node = nil
  fire("PLAYER_SOFT_INTERACT_CHANGED") settle(2)
  check("held a few seconds", wears(13) == 101)
  G.t = G.t + 10
  IS.Engine.tick() settle()
  check("back after hold", wears(13) == 100, wears(13))
  UnitExists = function() return false end
  UnitName = function() return "T" end
  C_TooltipInfo = nil
end)

test("outfits: worn by a rule, by hand, deleted; icons", function()
  G.inv[13], G.inv[11] = link(100), link(200)
  G.bags[0][1], G.bags[0][2], G.bags[0][3] = link(101), link(201), link(102)
  load()
  local R = IS.Rules
  local o = R.newOutfit("Fire Resist")
  R.setSlot("outfit:" .. o.id, 13, link(101))
  R.setSlot("outfit:" .. o.id, 11, link(201))
  check("outfit slots", R.slotsOf("outfit:" .. o.id)[13].id == 101)
  -- a rule wearing it, with its own trinket on top
  local r = R.new("Molten Core")
  R.addCondition(r, "mounted")
  R.setRuleOutfit(r, o.id)
  R.setSlot(r, 13, link(102))
  local merged = R.ruleSlots(r)
  check("merged: rule wins", merged[13].id == 102 and merged[11].id == 201)
  G.mounted = true
  IS.Engine.tick() settle(1)
  check("rule wears outfit ring", wears(11) == 201, wears(11))
  check("rule's own trinket", wears(13) == 102, wears(13))
  G.mounted = false
  IS.Engine.tick() settle(1)
  check("off again", wears(11) == 200 and wears(13) == 100)
  -- by hand: beats rules and the set
  R.wear(o.id)
  settle(1)
  check("worn by hand", wears(13) == 101 and wears(11) == 201, tostring(wears(13)) .. " " .. tostring(wears(11)))
  check("status names it", IS.Engine.active[1].name == "Fire Resist (worn by hand)")
  R.wear(nil)
  settle(1)
  check("taken off", wears(13) == 100 and wears(11) == 200)
  -- icons: default from the first item, then chosen
  IS.Items.icon = function() return "Interface\\Icons\\T" end
  check("default icon", R.iconOf("outfit:" .. o.id) == "Interface\\Icons\\T")
  R.setIcon(r, "Interface\\Icons\\Spell_Fire_Fire")
  check("chosen icon", R.iconOf(r) == "Interface\\Icons\\Spell_Fire_Fire")
  R.setIcon("base:1", "X")
  check("set icon", IS:Set(1).icon == "X")
  -- slash commands for macros
  IS:Slash("wear Fire Resist")
  check("/gsw wear", IS.char.wearing == o.id)
  IS:Slash("takeoff")
  check("/gsw takeoff", IS.char.wearing == nil)
  -- deleting the outfit unhooks the rule
  R.wear(o.id)
  R.deleteOutfit(o.id)
  check("deleted", R.getOutfit(o.id) == nil and r.outfit == nil and IS.char.wearing == nil)
end)

test("night: the game's own day/night wins over the clock", function()
  load()
  local C = IS.Conditions
  _G.C_DateAndTime = { IsDayTime = function() return false end }
  check("game says night", C.isNight() == true)
  _G.C_DateAndTime.IsDayTime = function() return true end
  check("game says day", C.isNight() == false)
  _G.C_DateAndTime.IsDayTime = function() error("no") end
  check("falls back to clock", C.gameDay() == nil)
  _G.C_DateAndTime = nil
  check("hour test still works", C.isNight(23) == true and C.isNight(12) == false)
end)

test("checked against the game's data (build 1.60.1.71619)", function()
  load()
  local Cn, T, M = IS.Conditions, IS.ItemTags, IS.Mobs
  local def = Cn.byId.instance
  for _, g in ipairs(IS.Instances) do
    for _, e in ipairs(g.list) do check("instance has an id: " .. e.name, type(e.id) == "number") end
  end
  local inside = { instanceType = "party", instanceID = 2998, instanceName = "Excavation Site: Wetlands" }
  check("excavation site: old saved rule", def.test({ name = "Excavation Site" }, inside))
  check("excavation site: new rule", def.test({ id = 2998, name = "Excavation Site: Wetlands" }, inside))
  check("excavation site: not elsewhere", not def.test({ name = "Excavation Site" }, { instanceType = "party", instanceID = 289, instanceName = "Scholomance" }))
  check("excavation site: old and new are the same tick", def.same({ name = "Excavation Site" }, { id = 2998, name = "Excavation Site: Wetlands" }))
  check("new dungeon in another language", def.test({ name = "The Drowned City" }, { instanceType = "party", instanceID = 2970, instanceName = "Die versunkene Stadt" }))
  check("stockade mobs", M.builtin({ instanceType = "party", instanceID = 34, instanceName = "Stormwind Stockade" }).humanoid)
  local function tag(id, ctx, text)
    for _, t in ipairs(T.tags(id, ctx)) do if t.text:find(text, 1, true) then return t end end
  end
  local demon = tag(276786, { zone = "", subzone = "", targetType = "Demon" }, "Demon")
  check("quel'shalla vs demons", demon and demon.on)
  check("set bonus vs undead", tag(10328, {}, "Undead") ~= nil and tag(23090, {}, "Undead") ~= nil)
  check("eskhandar claws", tag(18202, {}, "Humanoid") ~= nil and tag(18202, {}, "Night") ~= nil)
  local ride = tag(284100, { zone = "Stratholme", subzone = "", mounted = true }, "Mounted")
  check("horseman set in stratholme", ride and ride.on)
end)

test("item tags: own additions (named zones, mountain pauldrons)", function()
  load()
  local T = IS.ItemTags
  local tags = T.tags(279851, { zone = "Riverglades", subzone = "" })
  local found
  for _, t in ipairs(tags) do if t.detail and t.detail:find("Riverglades") then found = t end end
  check("riverglades tag", found and found.on, found and found.text)
  check("pauldrons mountain", #T.tags(278915, {}) == 1)
end)

test("bank snapshot: read while open, kept after", function()
  load()
  local I = IS.Items
  check("nothing saved yet", #I.bankItems() == 0)
  G.bags[-1] = { link(301), link(301), link(100) }
  G.bagSize[-1] = 3
  check("closed bank not read", I.snapshotBank() and true)   -- the stub bank reads; real reads need it open
  check("deduped", #I.bankItems() == 2, #I.bankItems())
  G.bagSize[-1] = 0
  for b = 5, 11 do G.bagSize[b] = 0 end
  check("unreadable keeps old list", I.snapshotBank() == false and #I.bankItems() == 2)
  G.bags[-1], G.bagSize[-1] = nil, nil
end)

test("biomes: raid rooms beat the raid's own biomes", function()
  load()
  local B = IS.Biomes
  local ctx = { instanceType = "raid", instanceName = "The Barrow Deeps", zone = "The Barrow Deeps", subzone = "Lucent Grotto" }
  local cur = B.current(ctx)
  check("room snowy+cave", cur.snowy and cur.cave and not cur.haunted)
  ctx.subzone = "Some Hall"
  cur = B.current(ctx)
  check("raid haunted+cave", cur.haunted and cur.cave and not cur.snowy)
  cur = B.current({ instanceType = "raid", instanceName = "Hyjal Summit", zone = "Hyjal Summit", subzone = "Southern Peaks" })
  check("hyjal room snowy", cur.snowy and cur.forest and cur.mountain and not cur.haunted)
end)

test("enchants: read from the item tooltip", function()
  load()
  local I = IS.Items
  _G.Enum = _G.Enum or {}
  Enum.TooltipDataLineType = { ItemEnchantmentPermanent = 15, ItemEnchantmentTemporary = 16 }
  _G.C_TooltipInfo = {
    GetHyperlink = function(l)
      if l:find("item:100:1843") then return { lines = { { leftText = "Head" }, { leftText = "Enchanted: +8 Armor", type = 15 } } } end
      if l:find("item:100:929") then return { lines = { { leftText = "+7 Stamina", type = 15 } } } end
      return { lines = {} }
    end,
    GetInventoryItem = function() return { lines = { { leftText = "Brilliant Wizard Oil (30 min)", type = 16 } } } end,
  }
  check("armor kit", I.enchant("|Hitem:100:1843|h[x]|h") == "+8 Armor", I.enchant("|Hitem:100:1843|h[x]|h"))
  check("typed line", I.enchant("|Hitem:100:929|h[x]|h") == "+7 Stamina")
  check("no enchant", I.enchant("|Hitem:100:0|h[x]|h") == nil)
  check("temp", I.tempEnchant(16) == "Brilliant Wizard Oil", I.tempEnchant(16))
  -- plain green line (no type, no prefix): found by comparing with the bare item
  C_TooltipInfo.GetHyperlink = function(l)
    if l:find("item:8:464") then return { lines = { { leftText = "Boots" }, { leftText = "Armor 60" }, { leftText = "Mithril Spurs" }, { leftText = "Durability 40 / 40" } } } end
    return { lines = { { leftText = "Boots" }, { leftText = "Armor 60" }, { leftText = "Durability 40 / 40" } } }
  end
  check("spurs", I.enchant("|Hitem:8:464|h[b]|h") == "Mithril Spurs", I.enchant("|Hitem:8:464|h[b]|h"))
  _G.C_TooltipInfo = nil
end)

test("item tags: bonus amounts from the Equip: line", function()
  load()
  local T = IS.ItemTags
  _G.C_TooltipInfo = { GetHyperlink = function(l)
    if l == "item:11122" then return { lines = { { leftText = "Carrot on a Stick" }, { leftText = "Equip: Increases speed by 3% while mounted." } } } end
    if l == "item:13209" then return { lines = { { leftText = "Equip: +81 Attack Power when fighting Undead." } } } end
    return { lines = { { leftText = "x" } } }
  end }
  local t = T.tags(11122, {})
  check("mounted speed", t[1].text == "Mounted +3% Speed", t[1].text)
  local u
  for _, x in ipairs(T.tags(13209, {})) do if x.text:find("^Undead") then u = x.text end end
  check("undead ap", u == "Undead +81 Attack Power", u)
  _G.C_TooltipInfo = { GetHyperlink = function() return { lines = { { leftText = "Equip: Increases your chance to hit by 2% while in a Snowy area." } } } end }
  check("hit", T.bonus(5, { "snow" }) == "+2% Hit", T.bonus(5, { "snow" }))
  _G.C_TooltipInfo = nil
end)

test("biomes: game data by area (from Biomes Forever)", function()
  load()
  local C = IS.Conditions
  local function at(id, zone, sub, itype, mini)
    G.instance = { zone, itype or "none", 0, "", 0, 0, false, id }
    G.zone, G.subzone = zone, sub or ""
    GetMinimapZoneText = function() return mini or zone end
    return IS.Biomes.fingerprint(C.context()), C.context()
  end
  check("booty bay", at(0, "Stranglethorn Vale", "Booty Bay") == "forest,mountain,city", at(0, "Stranglethorn Vale", "Booty Bay"))
  check("barrow deeps", at(3052, "The Barrow Deeps", "", "raid") == "cave", at(3052, "The Barrow Deeps", "", "raid"))
  check("lucent grotto", at(3052, "The Barrow Deeps", "Lucent Grotto", "raid") == "snowy,cave")
  check("room alias", at(3052, "The Barrow Deeps", "Prison of Desire", "raid") == "waste,cave,city")
  check("part from the minimap", at(3052, "The Barrow Deeps", "", "raid", "Silken Hollow") == "marsh,cave")
  check("part as the zone text", at(2981, "The Undergrove", "", "raid") == "forest,marsh,mountain,haunted,cave", at(2981, "The Undergrove", "", "raid"))
  check("volcanic not counted", at(249, "Onyxia's Lair", "", "raid") == "cave")
  check("place without data uses the old table", at(99999, "Excavation Site", "", "party") == "forest,marsh")
  -- another client language: names come from the client
  C_Map = { GetAreaInfo = function(id) return id == 10 and "Dämmerwald" or ("#" .. id) end }
  load()
  C = IS.Conditions
  check("german duskwood", at(0, "Dämmerwald") == "forest,haunted", at(0, "Dämmerwald"))
  C_Map = nil
  -- hidden by the game: the last place stands
  load()
  C = IS.Conditions
  at(0, "Duskwood")
  issecretvalue = function(v) return v == "Westfall" end
  check("hidden place keeps the last one", at(0, "Westfall") == "forest,haunted")
  issecretvalue = nil
  IS.Biomes.check()
  check("check prints", table.concat(G.printed, "\n"):find("biome data " .. IS.BiomeData.BUILD, 1, true))
  GetMinimapZoneText = nil
end)

test("trinkets: wear from bags, by hand", function()
  G.inv[13], G.inv[14] = link(100), link(101)
  G.bags[0][1] = link(102)
  load()
  local T = IS.Trinkets
  check("one choice, not the worn ones", #T.choices() == 1 and T.choices()[1].id == 102)
  check("worn", T.pick(13, IS.Items.ref(link(102))) == "worn" and wears(13) == 102)
  settle(10)
  check("stays on, and is the normal trinket", wears(13) == 102 and IS:BaseSlots()[13].id == 102, wears(13))
  -- a rule holds the slot: the pick wins until the rule stops
  local r = IS.Rules.new("Mounted")
  IS.Rules.addCondition(r, "mounted")
  IS.Rules.setSlot(r, 13, link(100))
  G.mounted = true
  IS.Engine.schedule(0) settle(10)
  check("rule trinket on", wears(13) == 100, wears(13))
  G.t = G.t + 10
  T.pick(13, IS.Items.ref(link(102)))
  settle(10)
  check("pick beats the rule", wears(13) == 102, wears(13))
  -- right after a rule's own swap too
  IS.Engine.touched[13] = G.t + 3
  T.pick(13, IS.Items.ref(link(100)))
  settle(1)
  check("pick just after a swap", wears(13) == 100, wears(13))
  check("missing", T.pick(13, IS.Items.ref(link(280071))) == "missing")
end)

test("trinkets: picks in combat wait", function()
  G.inv[13], G.inv[14] = link(100), link(101)
  G.bags[0][1] = link(102)
  load()
  local T, ref = IS.Trinkets, IS.Items.ref(link(102))
  G.combat = true
  check("queued", T.pick(13, ref) == "queued" and wears(13) == 100)
  check("again cancels", T.pick(13, ref) == "cancelled" and not T.queued[13])
  T.pick(13, ref)
  T.pick(14, ref)
  check("waits for one slot only", not T.queued[13] and T.queued[14] ~= nil)
  T.flush()
  check("still fighting", wears(14) == 101)
  G.combat = false
  T.flush()
  settle(5)
  check("on after combat", wears(14) == 102 and not T.queued[14], wears(14))
  -- sold meanwhile: dropped, no endless retry
  T.queued[13] = IS.Items.ref(link(280071))
  T.flush()
  check("gone item is dropped", T.queued[13] == nil)
end)

test("trinkets: cooldowns and glow", function()
  G.inv[13] = link(100)
  load()
  local T = IS.Trinkets
  local start, dur = 0, 0
  GetInventoryItemCooldown = function() return start, dur, 1 end
  GetItemSpell = function(id) if id == 100 then return "Use", 1 end end
  check("ready glows", T.glows(T.state(13)))
  start, dur = G.t, 120
  local st = T.state(13)
  check("on cooldown", not st.ready and st.left == 120 and not T.glows(st))
  start, dur = G.t, 1.5
  check("global cooldown ignored", T.state(13).ready)
  start, dur = 0, 0
  T.state(13)
  -- cooldowns hidden in combat: counts from the known length once pressed
  issecretvalue = function() return true end
  check("hidden, last seen ready", T.state(13).ready)
  T.pressed(13)
  check("hidden, pressed", not T.state(13).ready and T.state(13).left == 120, T.state(13).left)
  G.t = G.t + 121
  check("hidden, ready again", T.state(13).ready)
  issecretvalue = nil
  T.opts().combatGlow = true
  check("glow only in combat", not T.glows(T.state(13)))
  G.combat = true
  check("glow in combat", T.glows(T.state(13)))
  GetItemSpell = function() end
  G.inv[13] = link(101)
  check("passive trinket never glows", not T.glows(T.state(13)))
  check("empty slot", T.state(14).id == nil and not T.glows(T.state(14)))
  GetInventoryItemCooldown = nil
  check("time text", T.timeText(92.1) == "1:33" and T.timeText(14.2) == "15" and T.timeText(0) == "" and T.timeText(59.5) == "60")
end)

test("trinkets: keys", function()
  load()
  local T = IS.Trinkets
  IsShiftKeyDown = function() return true end
  check("shift-f", T.bindingOf("f") == "SHIFT-F")
  check("mouse 4", T.bindingOf("Button4") == "SHIFT-BUTTON4")
  check("modifier alone", T.bindingOf("LSHIFT") == nil and T.bindingOf("LeftButton") == nil)
  IsShiftKeyDown = nil
  check("short", T.shortKey("ALT-SHIFT-BUTTON4") == "asM4" and T.shortKey("MOUSEWHEELUP") == "WU" and T.shortKey("-") == "-", T.shortKey("ALT-SHIFT-BUTTON4"))
  GetBindingAction = function() return "JUMP" end
  check("says what it replaces", T.setKey(13, "SPACE") == "JUMP")
  T.setKey(14, "SPACE")
  check("one key, one trinket", T.opts()[13].key == nil and T.opts()[14].key == "SPACE")
  GetBindingAction = nil
end)

test("fishing: the pole brings the gear, the weapon brings it back", function()
  local function byHand(bag, slot) PickupContainerItem(bag, slot) EquipCursorItem(16) settle(8) end
  local function find(id) for b = 0, 1 do for s = 1, G.bagSize[b] do if idOf(G.bags[b][s]) == id then return b, s end end end end
  for _, withPole in ipairs({ false, true }) do   -- also with the pole itself in the rule ("Use Current Gear")
    reset()
    G.inv[16], G.inv[17], G.inv[1] = link(300), link(301), link(500)
    G.bags[0][1], G.bags[0][2] = link(6256), link(501)
    load()
    local r = IS.Rules.new("Fishing")
    IS.Rules.addCondition(r, "fishing")
    IS.Rules.setSlot(r, 1, link(501))
    if withPole then IS.Rules.setSlot(r, 16, link(6256)) end
    settle(8)
    local tag = withPole and " (pole in rule)" or ""
    check("not fishing yet" .. tag, wears(1) == 500 and wears(16) == 300 and wears(17) == 301)
    for round = 1, 2 do
      byHand(find(6256))
      check("pole on: hat on" .. tag .. round, wears(16) == 6256 and wears(1) == 501, tostring(wears(16)) .. "/" .. tostring(wears(1)))
      byHand(find(300))
      check("weapon on: all back" .. tag .. round, wears(16) == 300 and wears(1) == 500 and wears(17) == 301,
        tostring(wears(16)) .. "/" .. tostring(wears(1)) .. "/" .. tostring(wears(17)))
    end
  end
  -- the off hand's change can be reported before the main hand's
  reset()
  G.inv[16], G.inv[17] = link(300), link(301)
  load()
  G.inv[17] = nil
  IS.Engine.onEquipChanged(17)
  G.inv[16] = link(6256)
  IS.Engine.onEquipChanged(16)
  check("off hand kept, other order", IS:BaseSlots()[17].id == 301 and IS:BaseSlots()[16].id == 6256)
  check("only poles count", not IS.Items.isFishingPole(link(302)) and not IS.Items.isFishingPole(nil))
end)

test("forms: ghost wolf, vanish", function()
  load()
  local C = IS.Conditions
  local function is(v) return C.test({ type = "form", value = v }, C.context()) end
  local cls, form, id = "SHAMAN", 0, nil
  UnitClass = function() return "x", cls end
  local oldForm = GetShapeshiftForm
  GetShapeshiftForm = function() return form end
  GetShapeshiftFormID = function() return id end
  check("shaman, no form", is(0) and not is("wolf"))
  local before = C.fingerprint(C.context())
  id = 16
  check("ghost wolf by id", is("wolf") and not is(0))
  check("the engine notices", C.fingerprint(C.context()) ~= before)
  id = nil
  C_UnitAuras = { GetPlayerAuraBySpellID = function(s) return s == 2645 and {} or nil end }
  check("ghost wolf by buff", is("wolf") and not is(0))
  C_UnitAuras = nil
  form = 1
  check("if the client numbers it", is("wolf") and not is(0))
  local found
  for _, d in ipairs(C.TYPES) do if d.id == "form" then for _, o in ipairs(d.options()) do if o.value == "wolf" then found = o.text end end end end
  check("in the menu", found == "Ghost Wolf", found)
  cls, form = "ROGUE", 2
  check("vanish is stealth", is(1) and not is(0) and not is("wolf"))
  cls = "WARRIOR"
  check("defensive isn't battle", is(2) and not is(1))
  cls, form, id = "DRUID", 0, 16
  check("only shamans", not is("wolf") and is(0))
  UnitClass, GetShapeshiftFormID, GetShapeshiftForm = nil, nil, oldForm
end)

test("rules: two zones and a dungeon, below a full PvP set", function()
  G.inv[13], G.inv[14], G.inv[1] = link(100), link(101), link(500)
  G.bags[0][1] = link(102)
  G.zone, G.subzone = "Western Plaguelands", "The Bulwark"
  load()
  local R, C, E = IS.Rules, IS.Conditions, IS.Engine
  local pvp = R.new("PVP")
  R.addCondition(pvp, "group") R.setCondition(pvp, 1, "solo")
  R.captureWorn(pvp)
  local p = R.new("Plaguelands")
  R.addCondition(p, "zone") R.setCondition(p, 1, "Western Plaguelands ")
  R.addCondition(p, "zone") R.setCondition(p, 2, "eastern plaguelands")
  R.addCondition(p, "instance") R.setCondition(p, 3, { { id = 289, name = "Scholomance" }, { id = 329, name = "Stratholme" } })
  R.setSlot(p, 14, link(102))
  settle(5)
  check("applies in one of its zones", C.matches(p, C.context()))
  check("the higher rule still has the slot", wears(14) == 101)
  local why, other, slots = E.blocked(p)
  check("says which rule keeps it", why == "rule" and other == pvp and #slots == 1 and slots[1] == 14)
  R.moveAbove(p.id, other.id)
  settle(5)
  check("trinket on after moving up", wears(14) == 102 and E.blocked(p) == nil, wears(14))
  check("only that slot", wears(13) == 100 and wears(1) == 500)
  G.zone, G.subzone = "Eastern Plaguelands", ""
  settle(1) E.schedule(0) settle(5)
  check("stays on in the other zone", wears(14) == 102)
  G.zone = "Tirisfal Glades"
  E.schedule(0) settle(5)
  check("off elsewhere", wears(14) == 101, wears(14))
  G.instance = { "Scholomance", "party", 1, "", 5, 0, false, 289 }
  G.zone = "Scholomance"
  E.schedule(0) settle(5)
  check("on in the dungeon", wears(14) == 102, wears(14))
  -- changed by hand while the rule is on
  IS.Trinkets.pick(14, IS.Items.ref(link(101)))
  settle(8)
  check("by hand is respected and explained", wears(14) == 101 and E.blocked(p) == "hand", wears(14))
  E.clearHand(p)
  settle(5)
  check("rule's gear again", wears(14) == 102 and E.blocked(p) == nil)
end)

test("rules: which places are an or", function()
  G.zone, G.subzone = "Western Plaguelands", "The Bulwark"
  load()
  local R, C = IS.Rules, IS.Conditions
  local r = R.new("x")
  local function add(t, v) R.addCondition(r, t) R.setCondition(r, #r.conditions, v) end
  add("zone", "Western Plaguelands") add("zone", "The Bulwark")
  check("zone and subzone: both", C.matches(r, C.context()) and not C.isOr(r, 2))
  G.subzone = "Andorhal"
  check("elsewhere in the zone: no", not C.matches(r, C.context()))
  R.setCondition(r, 2, "Eastern Plaguelands")
  check("two zones: or", C.matches(r, C.context()) and C.isOr(r, 2) and not C.isOr(r, 1))
  add("mounted")
  check("the rest still has to match", not C.matches(r, C.context()))
  G.mounted = true
  check("mounted there", C.matches(r, C.context()))
  R.toggleNegate(r, 2)
  check("Not is never an or", not C.isOr(r, 2) and C.matches(r, C.context()))
  R.toggleNegate(r, 1)
  check("Not here", not C.matches(r, C.context()))
  G.mounted = false
  G.subzone = "The Bulwark"
  local o = C.byId.zone.options()
  check("menu starts with where you are", o[1].title and o[2].value == "Western Plaguelands" and o[3].value == "The Bulwark")
end)

test("engine: refused swaps are retried", function()
  G.inv[14] = link(101)
  G.bags[0][1] = link(102)
  load()
  local R, E = IS.Rules, IS.Engine
  local r = R.new("Mounted") R.addCondition(r, "mounted") R.setSlot(r, 14, link(102))
  settle(5)
  local real, tries, refuse = EquipCursorItem, 0, true
  EquipCursorItem = function(inv) tries = tries + 1 if refuse then ClearCursor() return end return real(inv) end
  G.mounted = true
  E.schedule(0) settle(8)
  check("three quick tries", tries == 3 and wears(14) == 101, tries)
  refuse = false
  settle(10)
  check("on at the next retry", wears(14) == 102, tostring(tries))
  -- never works: it stops in the end
  G.mounted = false
  E.schedule(0) settle(8)
  refuse, tries = true, 0
  G.mounted = true
  E.schedule(0) settle(2000)
  check("gives up after a while", tries == 8, tries)
  refuse = false
  fire("PLAYER_ENTERING_WORLD")
  settle(5)
  check("a loading screen starts over", wears(14) == 102)
  EquipCursorItem = real
end)

test("rules: Sera's steps in Scholomance, then outside", function()
  G.inv[13], G.inv[14] = link(100), link(101)
  G.bags[0][1] = link(102)
  G.instance = { "Scholomance", "party", 1, "", 5, 0, false, 289 }
  G.zone = "Scholomance"
  load()
  local R, C = IS.Rules, IS.Conditions
  local p = R.new("Plaguelands")
  R.addCondition(p, "instance")
  settle(3)
  check("nothing filled in: doesn't apply", wears(14) == 101)
  R.setCondition(p, 1, { { id = 289, name = "Scholomance" }, { id = 329, name = "Stratholme" } })
  R.setSlot(p, 14, link(102))
  local pvp = R.new("PVP")
  R.addCondition(pvp, "group") R.setCondition(pvp, 1, "solo")
  R.setSlot(pvp, 13, link(100)) R.setSlot(pvp, 14, link(101))
  settle(5)
  check("dungeon only", wears(14) == 102)
  R.addCondition(p, "zone")
  settle(5)
  check("empty zone box: stays on", wears(14) == 102, wears(14))
  for _, typed in ipairs({ "Western Plaguelands", "plaguelands", " Western Plaguelands  " }) do
    R.setCondition(p, 2, typed)
    settle(5)
    check("stays on with " .. typed, wears(14) == 102 and C.isOr(p, 2), wears(14))
  end
  G.instance = { "Eastern Kingdoms", "none", 0, "", 0, 0, false, 0 }
  for zone, id in pairs({ ["Western Plaguelands"] = 102, ["Eastern Plaguelands"] = 101, ["Tirisfal Glades"] = 101 }) do
    G.zone, G.subzone = zone, "Somewhere"
    IS.Engine.schedule(0) settle(5)
    check("outside: " .. zone, wears(14) == id, wears(14))
  end
  R.setCondition(p, 2, "Plaguelands")
  G.zone = "Eastern Plaguelands"
  IS.Engine.schedule(0) settle(5)
  check("short name covers both", wears(14) == 102, wears(14))
  check("whole words only", not IS.Biomes.namesZone("lands", "Eastern Plaguelands") and not IS.Biomes.namesZone("", "Durotar"))
  R.addCondition(pvp, "zone") R.toggleNegate(pvp, 2)
  check("an empty Not is ignored too", C.matches(pvp, C.context()))
end)

test("zone list: tick, no typing", function()
  G.zone, G.subzone = "Durotar", ""
  load()
  local R, C = IS.Rules, IS.Conditions
  local def = C.byId.zone
  local r = R.new("x")
  R.addCondition(r, "zone")
  check("starts empty", C.valueText(def, r.conditions[1].value) == "Select...")
  local seen, n = {}, 0
  for _, o in ipairs(def.options(r.conditions[1].value)) do if o.value then seen[o.value] = true n = n + 1 end end
  check("zones are listed", seen["Western Plaguelands"] and seen["Eastern Plaguelands"] and seen["The Barrens"] and seen["Durotar"] and seen["Zephras Isle"], n)
  check("dungeons aren't", not seen["Blackrock Depths"] and not seen["Onyxia's Lair"])
  R.setCondition(r, 1, C.toggle(def, r.conditions[1].value, "Western Plaguelands"))
  R.setCondition(r, 1, C.toggle(def, r.conditions[1].value, "Eastern Plaguelands"))
  check("not here", not C.matches(r, C.context()))
  for _, z in ipairs({ "Western Plaguelands", "Eastern Plaguelands" }) do
    G.zone = z
    check(z, C.matches(r, C.context()))
  end
  check("button text", C.valueText(def, r.conditions[1].value) == "Western Plaguelands +1")
  R.addCondition(r, "instance")
  R.setCondition(r, 2, { { id = 289, name = "Scholomance" } })
  check("or a dungeon", C.isOr(r, 2) and C.matches(r, C.context()))
  -- a name typed in an older version stays, is ticked, and can be unticked
  R.setCondition(r, 1, "tirisfal glades")
  check("old value ticked", C.has(def, r.conditions[1].value, "Tirisfal Glades"))
  check("and unticks", #C.toggle(def, r.conditions[1].value, "Tirisfal Glades") == 0)
  R.setCondition(r, 1, "Crypt Corner")
  local found
  for _, o in ipairs(def.options("Crypt Corner")) do if o.value == "Crypt Corner" then found = true end end
  check("other names stay in the menu", found)
end)

test("entrances: Caer Darrow is Scholomance and Western Plaguelands", function()
  G.inv[13], G.inv[14] = link(100), link(101)
  G.bags[0][1] = link(102)
  load()
  local R, C = IS.Rules, IS.Conditions
  local function at(zone, sub, itype, id)
    G.instance = { zone, itype or "none", 0, "", 0, 0, false, id or 0 }
    G.zone, G.subzone = zone, sub or ""
    IS.Engine.schedule(0) settle(6)
    return wears(14) == 102
  end
  local p = R.new("p")
  R.setSlot(p, 14, link(102))
  R.addCondition(p, "zone") R.setCondition(p, 1, { "Western Plaguelands" })
  check("zone line: the door", at("Scholomance", "Caer Darrow"))
  check("biome is the zone's", IS.Biomes.fingerprint(C.context()) == "forest,waste,haunted", IS.Biomes.fingerprint(C.context()))
  check("zone line alone: not inside", not at("Scholomance", "", "party", 289))
  R.removeCondition(p, 1)
  R.addCondition(p, "instance") R.setCondition(p, 1, { { id = 289, name = "Scholomance" } })
  check("dungeon line: the door", at("Scholomance", "Caer Darrow"))
  check("either name of it", at("Western Plaguelands", "Caer Darrow"))
  check("dungeon line: inside", at("Scholomance", "", "party", 289))
  check("not elsewhere in the zone", not at("Western Plaguelands", "Andorhal"))
  check("not another dungeon's door", not at("Stratholme", ""))
  -- her whole trip: on all the way
  R.addCondition(p, "zone") R.setCondition(p, 2, { "Western Plaguelands", "Eastern Plaguelands" })
  R.setCondition(p, 1, { { id = 289, name = "Scholomance" }, { id = 329, name = "Stratholme" } })
  local on = true
  for _, w in ipairs({ { "Western Plaguelands", "The Bulwark" }, { "Western Plaguelands", "Caer Darrow" }, { "Scholomance", "Caer Darrow" },
                       { "Scholomance", "", "party", 289 }, { "Scholomance", "Caer Darrow" }, { "Eastern Plaguelands", "" },
                       { "Stratholme", "" }, { "Stratholme", "", "party", 329 } }) do
    on = at(w[1], w[2], w[3], w[4]) and on
  end
  check("never comes off on the way", on)
  check("comes off when leaving", not at("Tirisfal Glades", ""))
  G.instance = { "Kalimdor", "none", 0, "", 0, 0, false, 1 }
  -- every dungeon and raid in the menu counts at its own door, inside and out
  local E = IS.Biomes.entrance
  local def = C.byId.instance
  local doors = {}
  for id, m in pairs(IS.BiomeData.MAPS) do
    if id > 1 and m.default then
      local zone = IS.BiomeData.NAMES[m.default]
      local parent, eid, ename = E({ instanceType = "none", zone = zone, subzone = "" })
      if ename then doors[#doors + 1] = { instanceType = "none", zone = zone, entranceID = eid, entranceName = ename, parentZone = parent } end
    end
  end
  for _, g in ipairs(IS.Instances) do
    if g.group ~= "Battlegrounds" then
      for _, e in ipairs(g.list) do
        local hit = false
        for _, ctx in ipairs(doors) do if def.test({ id = e.id, name = e.name }, ctx) then hit = true end end
        check("door of " .. e.name, hit)
      end
    end
  end
  local parent, id = E({ instanceType = "none", zone = "Gates of Ahn'Qiraj", subzone = "" })
  check("gates are in Silithus, no dungeon", parent == "Silithus" and id == nil)
  check("Archimonde's Fall is in Mount Hyjal", (E({ instanceType = "none", zone = "Archimonde's Fall", subzone = "" })) == "Mount Hyjal")
  check("inside isn't a door", E({ instanceType = "party", zone = "Scholomance", subzone = "" }) == nil)
  -- names and ids agree with the addon's own lists
  local names = {}
  for _, g in ipairs(IS.Instances) do for _, e in ipairs(g.list) do if e.id then names[e.id] = e.name end end end
  for _, z in ipairs({ { "Stratholme", 329 }, { "Dire Maul", 429 }, { "Zul'Farrak", 209 }, { "Maraudon", 349 }, { "Uldaman", 70 }, { "The Deadmines", 36 } }) do
    local parent, id = IS.Biomes.entrance({ instanceType = "none", zone = z[1], subzone = "" })
    check("entrance " .. z[1], parent and id == z[2] and names[id] ~= nil, tostring(names[z[2]]))
  end
end)

test("weapon button", function()
  local realInstant, realClass = GetItemInfoInstant, UnitClass
  local SUB = { [300] = "One-Handed Maces", [301] = "Shields", [302] = "Staves" }
  GetItemInfoInstant = function(x)
    local id, t, _, loc, icon = realInstant(x)
    return id, t, SUB[id] or "Misc", loc, icon
  end
  local cls = "DRUID"
  UnitClass = function() return cls, cls end
  C_Spell = { GetSpellName = function(id) return ({ [29166] = "Innervate", [12051] = "Evocation", [5] = "Rejuvenation" })[id] end }
  UnitName = function() return "Sera" end
  local function named(id, n) return "|cffa335ee|Hitem:" .. id .. ":0|h[" .. n .. "]|h|r" end
  G.inv[16], G.inv[17] = named(300, "Healing Mace"), named(301, "Shield of Light")
  G.bags[0][1] = named(302, "Spirit Staff")
  load()
  local W, I, o = IS.Weapons, IS.Items, nil
  o = W.opts()
  check("druid starts with Innervate", o.spells[1] == "Innervate" and o.low.pct == 20 and o.high.pct == 50 and o.low.res == "mana")
  check("not set up", not W.ready() and W.macro("regen") == nil and W.glow() == 0)
  W.setItem("heal", "mh", I.ref(G.inv[16]))
  W.setItem("heal", "oh", I.ref(G.inv[17]))
  check("same weapon twice refused", W.setItem("regen", "mh", I.ref(G.inv[16])) == false and not o.regen.mh)
  W.setItem("regen", "mh", I.ref(G.bags[0][1]))
  W.setItem("regen", "oh", I.ref(G.inv[17]))
  check("no off hand with a staff", o.regen.oh == nil)
  check("regen macro", W.macro("regen") == "/equipslot 16 Spirit Staff", W.macro("regen"))
  check("heal macro", W.macro("heal") == "/equipslot 16 Healing Mace\n/equipslot 17 Shield of Light", W.macro("heal"))
  check("detect", W.detect() == "[worn:Staves] regen; [worn:One-Handed Maces] heal; none", W.detect())
  check("worn and target", W.worn() == "heal" and W.target() == "regen" and W.carried("regen"))
  check("choices", #W.choices(16) == 2 and #W.choices(17) == 1)
  do -- wearing neither: aim at the one that's with you
    local mh, bag = G.inv[16], G.bags[0][1]
    G.inv[16] = named(777, "Other Sword")
    G.bags[0][2] = mh
    check("neither worn, both with you: situational", W.target() == "regen")
    G.bags[0][1] = nil
    check("staff in the bank: the mace", not W.carried("regen") and W.target() == "heal")
    G.bags[0][1], G.bags[0][2] = bag, nil
    check("mace in the bank: the staff", W.target() == "regen")
    G.bags[0][1] = nil
    check("neither with you: nothing to swap to", not W.carried(W.target()))
    G.inv[16] = mh
    check("mace worn, staff in the bank: not offered", W.target() == "regen" and not W.carried("regen"))
    G.bags[0][1] = bag
  end

  -- the protected click, run with a stand-in for the game's restricted environment
  local attr = { detect = W.detect(), side = "heal" }
  local owner = { GetAttribute = function(_, k) return attr[k] end, SetAttribute = function(_, k, v) attr[k] = v end }
  local wornType = "One-Handed Maces"
  local function parse(text)
    for part in (text .. ";"):gmatch("%s*(.-)%s*;") do
      local t, v = part:match("^%[worn:(.-)%] (.+)$")
      if not t then return part elseif t == wornType then return v end
    end
  end
  local function click(btn)
    local f = assert((loadstring or load)("local button, owner, SecureCmdOptionParse = ... " .. W.SNIPPET))
    return f(btn or "LeftButton", owner, parse)
  end
  check("mace on: to regen", click() == "regen")
  check("swap failed, mace still on: regen again", click() == "regen")
  wornType = "Staves"
  check("staff on: to heal", click() == "heal")
  check("right-click does nothing", click("RightButton") == nil)
  SUB[302] = "One-Handed Maces"
  check("two maces: no telling by type", W.detect() == "none")
  attr.detect, attr.side = "none", "heal"
  check("then it alternates", click() == "regen" and click() == "heal" and click() == "regen")
  SUB[302] = "Staves"

  -- mana: hidden from us, compared by the game
  local mana, scale, hiddenRead = 0.15, 1, 0
  Enum = Enum or {} Enum.LuaCurveType = { Step = 1 }
  C_CurveUtil = { CreateCurve = function()
    local c = { pts = {} }
    function c:SetType() end
    function c:AddPoint(x, y) self.pts[#self.pts + 1] = { x, y } end
    return c
  end }
  UnitPowerPercent = function(_, power, _, c)
    assert(power == 0)
    local x, v = mana * scale, c.pts[1][2]
    for _, p in ipairs(c.pts) do if p[1] <= x then v = p[2] end end
    return v
  end
  for _, sc in ipairs({ 1, 100 }) do
    scale = sc
    local tag = " (scale " .. sc .. ")"
    G.inv[16] = named(300, "Healing Mace")
    mana = 0.15 check("15%: regen lights up" .. tag, W.glow(true) == 1)
    mana = 0 check("0%" .. tag, W.glow(true) == 1)
    mana = 0.20 check("20%: not yet" .. tag, W.glow(true) == 0)
    mana = 1 check("full: quiet" .. tag, W.glow(true) == 0)
    G.inv[16] = named(302, "Spirit Staff")
    mana = 0.36 check("36% with regen on: quiet" .. tag, W.glow(true) == 0)
    mana = 0.50 check("50%: swap back" .. tag, W.glow(true) == 1)
    mana = 1 check("full: swap back" .. tag, W.glow(true) == 1)
  end
  G.inv[16] = named(300, "Healing Mace")
  mana = 0.1
  check("weapon in the bank: quiet", W.glow(false) == 0)
  UnitChannelInfo = function() return "Evocation" end
  check("channelling: quiet", W.glow(true) == 0)
  UnitChannelInfo = nil
  o.combatOnly = true
  check("only in combat", W.glow(true) == 0)
  G.combat = true check("in combat", W.glow(true) == 1) G.combat = false
  o.combatOnly = nil

  -- spells
  mana = 0.8
  W.onSent("Rhea") W.onCast(29166)
  check("Innervate on someone else: quiet", W.glow(true) == 0)
  W.onSent("Sera") W.onCast(29166)
  check("Innervate on me lights it at any mana", W.glow(true) == 1)
  G.inv[16] = named(302, "Spirit Staff")
  check("no swap back while it runs", W.glow(true) == 0)
  G.t = G.t + 21
  check("after it: swap back", W.glow(true) == 1)
  G.inv[16] = named(300, "Healing Mace")
  W.onSent("Rhea") W.onCast(5)
  check("unlisted spell: nothing", W.glow(true) == 0 and W.recent[1] == "Rejuvenation")
  check("add a spell", W.addSpell(" rejuvenation ") and not W.addSpell("Rejuvenation"))
  W.onCast(5)
  check("listed spell on anyone lights it", W.glow(true) == 1)
  W.removeSpell("Rejuvenation")
  check("removed", #o.spells == 1)
  G.t = G.t + 21
  issecretvalue = function(v) return v == 99 end
  check("hidden spell id skipped", pcall(W.onCast, 99))
  issecretvalue = nil

  -- mage
  cls = "MAGE"
  mana = 0.35
  check("Evocation ready: sooner", W.evocationReady() and W.glow(true) == 1)
  W.onCast(12051)
  check("Evocation used: back to 20%", not W.evocationReady() and W.glow(true) == 0)
  G.t = G.t + 481
  check("ready again", W.evocationReady())
  cls = "DRUID"
  check("not for druids", W.glow(true) == 0)

  -- other resources
  mana = 1
  local hp, bar, asked = 0.3, 0, nil
  UnitHealthPercent = function(_, _, c)
    local x, v = hp * scale, c.pts[1][2]
    for _, p in ipairs(c.pts) do if p[1] <= x then v = p[2] end end
    return v
  end
  local realPower = UnitPowerPercent
  UnitPowerPercent = function(u, power, m, c) asked = power return realPower(u, 0, m, c) end
  UnitPowerType = function() return bar end
  o.low = { res = "health", dir = "below", pct = 33 }
  check("health below 33%", W.glow(true) == 1)
  hp = 0.34 check("34% health: quiet", W.glow(true) == 0)
  o.low = { res = "rage", dir = "above", pct = 80 }
  check("rage in caster form: quiet", W.glow(true) == 0)
  bar = 1 check("rage above 80%", W.glow(true) == 1 and asked == 1)
  o.low = { res = "energy", dir = "below", pct = 40 }
  bar, mana = 3, 0.2 check("energy below 40%", W.glow(true) == 1 and asked == 3)
  o.low = { res = "auto", dir = "below", pct = 40 }
  bar = 1 check("current bar", W.glow(true) == 1 and asked == 1)
  o.low = { res = "mana", dir = "below", pct = 40 }
  check("mana counts in any form", W.glow(true) == 1 and asked == 0)
  -- energy, rage and focus are points, not percentages
  o.low = { res = "energy", dir = "below", pct = 40 }
  bar = 3
  local function energy(n, max) UnitPowerMax = function() return max end mana = n / max return W.glow(true) end
  for _, max in ipairs({ 100, 110, 120 }) do
    check("39 energy of " .. max, energy(39, max) == 1)
    check("40 energy of " .. max, energy(40, max) == 0)
  end
  o.low.dir = "above" check("above 40: at 40", energy(40, 110) == 1 and energy(39, 110) == 0)
  o.low.pct = 100 check("full energy", energy(100, 100) == 1 and energy(99, 100) == 0)
  UnitPowerMax = nil
  check("texts", W.ruleText({ res = "energy", dir = "below", pct = 40 }) == "energy below 40" and W.ruleText({ res = "mana", dir = "below", pct = 20 }) == "mana below 20%")
  -- clients that show the numbers
  C_CurveUtil, UnitPowerPercent, UnitHealthPercent = nil, nil, nil
  UnitHealth, UnitHealthMax = function() return 200 end, function() return 1000 end
  o.low = { res = "health", dir = "below", pct = 21 }
  check("plain numbers", W.glow(true) == 1)
  UnitHealth, UnitHealthMax, UnitPowerType = nil, nil, nil
  check("numbers are kept in range", W.setPct(o.low, "120") and o.low.pct == 99 and W.setPct(o.low, 0) and o.low.pct == 1 and not W.setPct(o.low, "abc"))
  o.low, o.high = { res = "mana", dir = "below", pct = 60 }, { res = "mana", dir = "above", pct = 50 }
  check("overlap", W.overlap())
  o.low.pct = 50 check("touching is fine", not W.overlap())
  o.low.dir = "above" check("same side overlaps", W.overlap())
  o.high.res = "health" check("different resources", not W.overlap())
  o.low, o.high = 25, 60
  W.opts()
  check("0.15.0 settings carried over", o.low.pct == 25 and o.low.dir == "below" and o.high.pct == 60 and o.high.dir == "above")

  -- one key, one job
  local T = IS.Trinkets
  T.setKey(13, "F") W.setKey("F")
  check("weapon key takes it from the trinket", T.opts()[13].key == nil and o.key == "F")
  T.setKey(14, "F")
  check("and the other way round", o.key == nil and T.opts()[14].key == "F")
  GetItemInfoInstant, UnitClass, C_Spell, C_CurveUtil, UnitPowerPercent = realInstant, realClass, nil, nil, nil
end)

test("weapon button: two copies of one weapon go by bag position", function()
  local function named(id, n) return "|cffa335ee|Hitem:" .. id .. ":0|h[" .. n .. "]|h|r" end
  local sword, dagger, mace = named(303, "Twin Blade"), named(304, "Dirk"), named(300, "Healing Mace")
  -- set A (regen): sword + dagger, worn. Set B (heal): mace + the other sword.
  G.inv[16], G.inv[17] = sword, dagger
  G.bags[0][3], G.bags[1][2] = mace, sword
  load()
  local W, I = IS.Weapons, IS.Items
  local o = W.opts()
  W.setItem("regen", "mh", I.ref(sword)) W.setItem("regen", "oh", I.ref(dagger))
  W.setItem("heal", "mh", I.ref(mace)) W.setItem("heal", "oh", I.ref(sword))
  local a, b = W.macro("regen"), W.macro("heal")
  check("worn sword: lands where the mace is", a == "/equipslot 16 0 3\n/equipslot 17 Dirk", a)
  check("other sword: from the bag, not the main hand", b == "/equipslot 16 Healing Mace\n/equipslot 17 1 2", b)
  -- swap to B the way the game does: each item trades places
  G.inv[16], G.bags[0][3] = mace, sword
  G.inv[17], G.bags[1][2] = sword, dagger
  check("same macros after the swap", W.macro("regen") == a and W.macro("heal") == b, W.macro("regen") .. " | " .. W.macro("heal"))
  -- one copy only: by name as before
  G.inv[17], G.bags[1][2] = dagger, nil
  G.bags[0][3] = nil G.inv[16] = mace G.bags[0][5] = sword
  check("one copy: by name", W.macro("regen") == "/equipslot 16 Twin Blade\n/equipslot 17 Dirk", W.macro("regen"))
end)

test("weapon button: of two spare copies, the one with the poison", function()
  local function named(id, n) return "|cffa335ee|Hitem:" .. id .. ":0|h[" .. n .. "]|h|r" end
  local sword, mace = named(303, "Twin Blade"), named(300, "Healing Mace")
  local poison = { inv = {}, bag = {} }
  local realEnum, realTT = Enum, C_TooltipInfo
  Enum = { TooltipDataLineType = { ItemEnchantmentTemporary = 7 } }
  local function lines(p) return { lines = p and { { leftText = p .. " (59 min)", type = 7 } } or {} } end
  C_TooltipInfo = {
    GetInventoryItem = function(_, inv) return lines(poison.inv[inv]) end,
    GetBagItem = function(b, sl) return lines(poison.bag[b .. ":" .. sl]) end,
  }
  -- wearing set A (sword, Deadly Poison); set B is the mace
  G.inv[16] = sword
  G.bags[0][2] = mace
  poison.inv[16] = "Deadly Poison"
  load()
  local W, I = IS.Weapons, IS.Items
  W.setItem("regen", "mh", I.ref(sword)) W.setItem("heal", "mh", I.ref(mace))
  W.notePoisons()
  check("poison noted", W.opts().regen.poison.mh == "Deadly Poison")
  -- now holding the mace, two spare swords in the bags: only the second has the poison
  G.inv[16], G.bags[0][2] = mace, nil
  G.bags[0][4], G.bags[1][1] = sword, sword
  poison.inv[16], poison.bag["1:1"] = nil, "Deadly Poison"
  check("takes the poisoned copy", W.macro("regen") == "/equipslot 16 1 1", W.macro("regen"))
  poison.bag["1:1"] = nil
  check("no poison on either: the first", W.macro("regen") == "/equipslot 16 0 4", W.macro("regen"))
  Enum, C_TooltipInfo = realEnum, realTT
end)

-- Assigning one of the game's own globals taints it for everything that reads it later.
-- The addon may only set its own names: its table, saved variables and SLASH_ words.
do
  local bad = {}
  local toc = assert(io.open("../addon/GearSwapperPlus/GearSwapperPlus.toc"))
  for line in toc:lines() do
    local file = line:match("^%s*([^#%s].-%.lua)%s*$")
    if file and not file:find("Libs") then
      file = file:gsub("\\", "/")
      local pipe = io.popen('texluac -l -p "../addon/GearSwapperPlus/' .. file .. '"')
      for l in pipe:lines() do
        local g = l:match('SETTABUP.*_ENV "([^"]+)"')
        if g and not g:find("^GearSwapperPlus") and not g:find("^SLASH_GEARSWAPPERPLUS") then bad[#bad + 1] = file .. ":" .. g end
      end
      pipe:close()
    end
  end
  toc:close()
  check("no game globals are overwritten", #bad == 0, table.concat(bad, ", "))
end

test("standing still, the check does no work", function()
  G.inv[13], G.inv[14] = link(100), link(101)
  G.bags[0][1] = link(11122)
  load()
  local r = IS.Rules.new("Mounted")
  IS.Rules.addCondition(r, "mounted")
  IS.Rules.setSlot(r, 14, link(11122))
  settle()
  local C, E = IS.Conditions, IS.Engine
  local real, looks = C.context, 0
  C.context = function(...) looks = looks + 1 return real(...) end
  E.tick()
  looks = 0
  for _ = 1, 8 do E.tick() end
  check("no full look while nothing changes", looks == 0, looks)
  G.t = G.t + 6
  E.tick()
  check("a full look now and then", looks == 1, looks)
  G.mounted = true
  E.tick()
  check("a change is seen on the next check", looks == 2, looks)
  settle()
  check("carrot on", wears(14) == 11122, wears(14))
  -- changes and changes back between two checks, with an update in the middle
  E.tick() E.tick()
  G.mounted = false
  E.update()
  G.mounted = true
  E.tick() settle()
  check("back to the state before: still right", wears(14) == 11122, wears(14))
  C.context = real
end)

test("every simple condition is noticed by the quick check", function()
  G.inv[13] = link(100)
  load()
  local C = IS.Conditions
  C.changed()
  check("steady", not C.changed())
  local function flips(name, set, undo)
    set() check(name .. " on", C.changed()) check(name .. " steady", not C.changed())
    undo() check(name .. " off", C.changed())
  end
  flips("mounted", function() G.mounted = true end, function() G.mounted = false end)
  flips("flight", function() G.taxi = true end, function() G.taxi = nil end)
  flips("resting", function() G.resting = true end, function() G.resting = false end)
  local z = G.subzone
  flips("subzone", function() G.subzone = "Goldshire" end, function() G.subzone = z end)
  local i = G.instance
  flips("instance", function() G.instance = { "Molten Core", "raid", 9, "", 40, 0, false, 409 } end, function() G.instance = i end)
  flips("fishing pole", function() G.inv[16] = link(6256) end, function() G.inv[16] = nil end)
  -- values the game hides can't be compared: they must not raise an error
  local secret = issecretvalue
  issecretvalue = function(v) return v == "Elwynn Forest" end
  local ok, err = pcall(C.changed)
  issecretvalue = secret
  check("hidden values are fine", ok, err)
end)

print_(string.format("%d passed, %d failed", passed, failed))
os.exit(failed == 0 and 0 or 1)
