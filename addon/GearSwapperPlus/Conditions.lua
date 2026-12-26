-- Conditions.lua: what a rule can check, and the snapshot of the player's situation.
-- A condition saved in a rule: { type = "<id>", value = <any>, negate = bool }.
-- kind: "flag" (no value, true or false), "choice" (pick from a menu), "text" (typed).
local _, IS = ...
IS = IS or {}

local C = {}
IS.Conditions = C
C.TYPES = {}
C.byId = {}

local function lower(s) return tostring(s or ""):lower() end

local function add(def)
  C.TYPES[#C.TYPES + 1] = def
  C.byId[def.id] = def
end

----------------------------------------------------------------------
-- Multi-choice conditions (def.multi): the value is a list, and the
-- condition is true when any item in it is. A single value saved by an
-- older version counts as a list of one.
----------------------------------------------------------------------
function C.values(def, v)
  if not (def and def.multi) then return { v } end
  if v == nil or v == "" then return {} end
  if type(v) == "table" and v.id == nil and v.name == nil then return v end
  return { v }
end

local function same(def, a, b)
  if def.same then return def.same(a, b) end
  return a == b
end

function C.has(def, v, item)
  for _, x in ipairs(C.values(def, v)) do
    if same(def, x, item) then return true end
  end
  return false
end

-- A new list with item added, or removed if it was there.
function C.toggle(def, v, item)
  local out, found = {}, false
  for _, x in ipairs(C.values(def, v)) do
    if same(def, x, item) then found = true else out[#out + 1] = x end
  end
  if not found then out[#out + 1] = item end
  return out
end

-- "Molten Core", "Molten Core +2", or "Select..." for none.
function C.valueText(def, v)
  if C.isBlank(def, v) then return "Select..." end
  if not def.text then return tostring(v) end
  if not def.multi then return def.text(v) end
  local list = C.values(def, v)
  if #list == 0 then return "..." end
  local first = def.text(list[1]) or "?"
  if #list == 1 then return first end
  return first .. " +" .. (#list - 1)
end

-- Every item spelled out, for tooltips: "Molten Core or Onyxia's Lair".
function C.valueList(def, v)
  if not (def.text and def.multi) then return C.valueText(def, v) end
  local names = {}
  for _, x in ipairs(C.values(def, v)) do names[#names + 1] = def.text(x) or "?" end
  if #names == 0 then return "(nothing selected)" end
  return table.concat(names, " or ")
end

----------------------------------------------------------------------
-- Snapshot of the player's situation
----------------------------------------------------------------------
local function class()
  return UnitClass and (select(2, UnitClass("player"))) or nil
end

-- Ghost Wolf isn't a stance: the stance bar and its numbers can leave it out. It
-- has a fixed form id, and a buff.
local WOLF_FORM, WOLF_SPELL = 16, 2645
local function inGhostWolf()
  if class() ~= "SHAMAN" then return false end
  if GetShapeshiftFormID then
    local ok, id = pcall(GetShapeshiftFormID)
    if ok and not (issecretvalue and issecretvalue(id)) and id == WOLF_FORM then return true end
  end
  if C_UnitAuras and C_UnitAuras.GetPlayerAuraBySpellID then
    local ok, aura = pcall(C_UnitAuras.GetPlayerAuraBySpellID, WOLF_SPELL)
    if ok and type(aura) == "table" then return true end
  end
  return false
end

-- The stance bar number (0 = none), or "wolf" for a Ghost Wolf the bar doesn't have.
function C.currentForm()
  local f = (GetShapeshiftForm and GetShapeshiftForm()) or 0
  if f == 0 and inGhostWolf() then return "wolf" end
  return f
end

local PLACE = { "instanceName", "instanceType", "instanceID", "zone", "subzone", "zoneText", "minimap" }
local lastPlace = { instanceType = "none", zone = "", subzone = "", zoneText = "", minimap = "" }

function C.context()
  local ctx = { instanceType = "none", zone = "", subzone = "" }
  if GetInstanceInfo then
    local name, itype, _, _, _, _, _, iid = GetInstanceInfo()
    ctx.instanceName = name
    ctx.instanceType = itype or "none"
    ctx.instanceID = iid
  end
  ctx.zone = (GetRealZoneText and GetRealZoneText()) or ""
  ctx.subzone = (GetSubZoneText and GetSubZoneText()) or ""
  ctx.zoneText = (GetZoneText and GetZoneText()) or ""
  ctx.minimap = (GetMinimapZoneText and GetMinimapZoneText()) or ""
  -- what the game hides from addons keeps its last known value; what it still
  -- shows counts, and a hidden subzone is dropped once the place around it changed
  local hidden = {}
  for _, k in ipairs(PLACE) do
    if issecretvalue and issecretvalue(ctx[k]) then hidden[k] = true ctx[k] = lastPlace[k] end
  end
  if ctx.zone ~= lastPlace.zone or ctx.instanceID ~= lastPlace.instanceID then
    for _, k in ipairs({ "subzone", "zoneText", "minimap" }) do
      if hidden[k] then ctx[k] = "" end
    end
  end
  for _, k in ipairs(PLACE) do lastPlace[k] = ctx[k] end
  ctx.parentZone, ctx.entranceID, ctx.entranceName = IS.Biomes.entrance(ctx)
  -- the game also says "mounted" on a flight path: that has its own condition
  ctx.taxi = (UnitOnTaxi and UnitOnTaxi("player")) and true or false
  ctx.riding = (not ctx.taxi and IsMounted and IsMounted()) and true or false
  -- Options > No Mounted Gear in Battlegrounds: there, riding doesn't count as
  -- Mounted, so you're never caught in combat wearing a carrot
  ctx.mountIgnored = ctx.riding and ctx.instanceType == "pvp" and IS.char ~= nil and IS.char.noMountBG == true
  ctx.mounted = ctx.riding and not ctx.mountIgnored
  ctx.resting = (IsResting and IsResting()) and true or false
  ctx.swimming = (IsSwimming and IsSwimming()) and true or false
  ctx.fishing = IS.Items ~= nil and IS.Items.isFishingPole(IS.Items.invLink(16))
  ctx.pvp = (UnitIsPVP and UnitIsPVP("player")) and true or false
  if IsInRaid and IsInRaid() then ctx.group = "raid"
  elseif IsInGroup and IsInGroup() then ctx.group = "party"
  else ctx.group = "solo" end
  ctx.form = C.currentForm()
  if UnitExists and UnitExists("target") and not (UnitIsDead and UnitIsDead("target")) then
    -- Forever can hide these from addons (secret values): treat as unknown
    local tt = UnitCreatureType and UnitCreatureType("target") or nil
    local tn = UnitName and UnitName("target") or nil
    if issecretvalue and issecretvalue(tt) then tt = nil end
    if issecretvalue and issecretvalue(tn) then tn = nil end
    ctx.targetType, ctx.targetName = tt, tn
  end
  if IS.Biomes then ctx.biomes, ctx.biomeSource = IS.Biomes.current(ctx) end
  if IS.Mobs then ctx.instMobs, ctx.instMobsSource = IS.Mobs.current(ctx) end
  if IS.Specs then
    ctx.spec = IS.Specs.active()
    ctx.tree = IS.Specs.mainTree(ctx.spec)
  end
  ctx.night = C.isNight()
  ctx.nearby = C.scanNearby()
  if IS.Gather then ctx.gather, ctx.node = IS.Gather.scan(), IS.Gather.node end
  return ctx
end

-- Night: the game's own day/night cycle (C_DateAndTime.IsDayTime) when the
-- client has it, else the server clock with /gsw night hours.
C.NIGHT_DEFAULT = { start = 21, stop = 6 }

-- true = day, false = night, nil = the game doesn't say
function C.gameDay()
  local fn = C_DateAndTime and C_DateAndTime.IsDayTime
  if not fn then return nil end
  local ok, v = pcall(fn)
  if not ok or (issecretvalue and issecretvalue(v)) or type(v) ~= "boolean" then return nil end
  return v
end

function C.nightHours()
  local n = IS.db and IS.db.night
  if n and n.start and n.stop then return n.start, n.stop end
  return C.NIGHT_DEFAULT.start, C.NIGHT_DEFAULT.stop
end

function C.isNight(hour)
  if not hour then
    local day = C.gameDay()
    if day ~= nil then return not day end
    if not GetGameTime then return false end
    hour = GetGameTime()
  end
  local s, e = C.nightHours()
  if s == e then return false end
  if s < e then return hour >= s and hour < e end
  return hour >= s or hour < e     -- wraps past midnight
end

-- Creature types of living enemies with a nameplate showing (nameplates must be on).
-- A type counts as nearby for NEARBY_HOLD seconds after it was last seen, so
-- walking past a mob doesn't swap gear back and forth.
C.NEARBY_HOLD = 8
C.lastSeen = {}
C.nearbyRev = 0        -- goes up when a type joins or leaves C.lastSeen
local PLATES = {}
for i = 1, 40 do PLATES[i] = "nameplate" .. i end

-- Look at the nameplates and bring C.lastSeen up to date (makes no tables).
local function sweepNearby(now)
  for i = 1, 40 do
    local unit = PLATES[i]
    if UnitExists and UnitExists(unit) and not (UnitIsDead and UnitIsDead(unit))
       and (not UnitCanAttack or UnitCanAttack("player", unit)) then
      local t = UnitCreatureType and UnitCreatureType(unit)
      if type(t) == "string" and not (issecretvalue and issecretvalue(t)) then
        t = t:lower()
        if not C.lastSeen[t] then C.nearbyRev = C.nearbyRev + 1 end
        C.lastSeen[t] = now
        if IS.Mobs then IS.Mobs.observe(unit, t) end
      end
    end
  end
  for t, at in pairs(C.lastSeen) do
    if now - at > C.NEARBY_HOLD then
      C.lastSeen[t] = nil
      C.nearbyRev = C.nearbyRev + 1
    end
  end
end

function C.scanNearby(now)
  sweepNearby(now or (GetTime and GetTime()) or 0)
  local out = {}
  for t in pairs(C.lastSeen) do out[t] = true end
  return out
end

function C.nearbyKey(set)
  local list = {}
  for t in pairs(set or {}) do list[#list + 1] = t end
  table.sort(list)
  return table.concat(list, ",")
end

-- A string that changes whenever anything a condition reads changes.
function C.fingerprint(ctx)
  return table.concat({
    tostring(ctx.instanceType), tostring(ctx.instanceID), ctx.zone, ctx.subzone,
    tostring(ctx.mounted), tostring(ctx.taxi), tostring(ctx.resting), tostring(ctx.swimming), tostring(ctx.fishing),
    tostring(ctx.pvp), ctx.group, tostring(ctx.form), tostring(ctx.targetType), tostring(ctx.targetName),
    IS.Biomes and IS.Biomes.fingerprint(ctx) or "", IS.Mobs and IS.Mobs.fingerprint(ctx) or "", tostring(ctx.night), C.nearbyKey(ctx.nearby), IS.Gather and IS.Gather.key(ctx.gather) or "", tostring(ctx.spec), tostring(ctx.tree),
  }, "|")
end

-- Did anything the game reports change since the last call? The Engine asks this
-- twice a second and on busy events, so it only compares values and makes no
-- tables: context() and fingerprint() are for when the answer is yes.
local raw, rawChanged = {}, false
local function note(i, v)
  if issecretvalue and issecretvalue(v) then v = "secret" end   -- can't be compared
  if raw[i] ~= v then raw[i] = v rawChanged = true end
end

function C.changed()
  rawChanged = false
  local name, itype, iid, _
  if GetInstanceInfo then name, itype, _, _, _, _, _, iid = GetInstanceInfo() end
  note(1, name) note(2, itype) note(3, iid)
  note(4, GetRealZoneText and GetRealZoneText())
  note(5, GetSubZoneText and GetSubZoneText())
  note(6, GetZoneText and GetZoneText())
  note(7, GetMinimapZoneText and GetMinimapZoneText())
  note(8, UnitOnTaxi and UnitOnTaxi("player"))
  note(9, IsMounted and IsMounted())
  note(10, IS.char and IS.char.noMountBG)
  note(11, IsResting and IsResting())
  note(12, IsSwimming and IsSwimming())
  note(13, IS.Items and IS.Items.isFishingPole(IS.Items.invLink(16)))
  note(14, UnitIsPVP and UnitIsPVP("player"))
  note(15, IsInRaid and IsInRaid())
  note(16, IsInGroup and IsInGroup())
  note(17, C.currentForm())
  local target = UnitExists and UnitExists("target") and not (UnitIsDead and UnitIsDead("target"))
  note(18, target)
  note(19, target and UnitCreatureType and UnitCreatureType("target"))
  note(20, target and UnitName and (UnitName("target")))
  note(21, IS.Specs and IS.Specs.active())
  note(22, C.isNight())
  sweepNearby((GetTime and GetTime()) or 0)
  note(23, C.nearbyRev)
  note(24, IS.Gather and IS.Gather.sweep())
  note(25, IS.Mobs and IS.Mobs.rev)
  return rawChanged
end

----------------------------------------------------------------------
-- Condition types
----------------------------------------------------------------------
local INSTANCE_TYPES = {
  { value = "none",  text = "Open World" },
  { value = "party", text = "Dungeon" },
  { value = "raid",  text = "Raid" },
  { value = "pvp",   text = "Battleground" },
  { value = "arena", text = "Arena" },
}

local function textOf(list, v)
  for _, o in ipairs(list) do
    if o.value == v then return o.text end
  end
  return tostring(v)
end

add({
  id = "instancetype", label = "Instance Type", kind = "choice", multi = true,
  options = function() return INSTANCE_TYPES end,
  text = function(v) return textOf(INSTANCE_TYPES, v) end,
  test = function(v, ctx) return ctx.instanceType == v end,
})

-- value = { id = instanceId, name = "..." }
add({
  id = "instance", label = "Instance", kind = "choice", multi = true,
  options = function()
    local out = {}
    local ctx = C.context()
    if ctx.instanceType ~= "none" and ctx.instanceID then
      out[#out + 1] = { value = { id = ctx.instanceID, name = ctx.instanceName },
                        text = "Current Instance: " .. tostring(ctx.instanceName) }
    end
    for _, g in ipairs(IS.Instances) do
      out[#out + 1] = { title = true, text = g.group }
      for _, e in ipairs(g.list) do
        out[#out + 1] = { value = { id = e.id, name = e.name }, text = e.name }
      end
    end
    return out
  end,
  text = function(v) return type(v) == "table" and (v.name or ("Instance " .. tostring(v.id))) or "?" end,
  same = function(a, b)
    if type(a) ~= "table" or type(b) ~= "table" then return false end
    local ai, bi = a.id or IS.InstanceId(a.name), b.id or IS.InstanceId(b.name)
    if ai and bi then return ai == bi end
    return IS.Biomes.norm(a.name) == IS.Biomes.norm(b.name)
  end,
  -- By id; by name for a place the list doesn't have.
  test = function(v, ctx)
    if type(v) ~= "table" then return false end
    local id = v.id or IS.InstanceId(v.name)
    if ctx.instanceType == "none" then       -- at its door counts (Biomes.entrance)
      if not ctx.entranceID then return false end
      if id == ctx.entranceID then return true end
      return v.name ~= nil and IS.Biomes.norm(v.name) == IS.Biomes.norm(ctx.entranceName)
    end
    if id and ctx.instanceID and ctx.instanceID == id then return true end
    return v.name ~= nil and IS.Biomes.norm(v.name) == IS.Biomes.norm(ctx.instanceName)
  end,
})

-- WoW Forever biomes (see Biomes.lua for how the current biome is worked out).
add({
  id = "biome", label = "Biome", kind = "choice", multi = true,
  options = function()
    local out = {}
    for _, b in ipairs(IS.Biomes.LIST) do out[#out + 1] = { value = b.id, text = b.name } end
    return out
  end,
  text = function(v) return IS.Biomes.name(v) end,
  test = function(v, ctx) return ctx.biomes ~= nil and ctx.biomes[v] == true end,
})

-- Zones and subzones, ticked in a list. The values are names as the game shows
-- them (case doesn't matter). A subzone can be ticked while you're there, or typed.
C.TYPE_NAME = "\1type"      -- the menu's "Type a Name..." entry
add({
  id = "zone", label = "Zone", kind = "choice", multi = true, typed = true,
  options = function(value)
    local out, listed = {}, {}
    local ctx = C.context()
    local here = {}
    local zone = ctx.parentZone or ctx.zone
    if ctx.instanceType == "none" and zone ~= "" then
      here[1] = { value = zone, text = zone .. " (whole zone)" }
    end
    if ctx.subzone ~= "" and ctx.subzone ~= ctx.zone then
      here[#here + 1] = { value = ctx.subzone, text = ctx.subzone .. " (only this part)" }
    end
    if #here > 0 then out[1] = { title = true, text = "Where You Are Now" } end
    for _, o in ipairs(here) do out[#out + 1] = o listed[lower(o.value)] = true end
    local zones = {}
    for _, g in ipairs(IS.Biomes.zoneList()) do
      zones[#zones + 1] = { title = true, text = g.group }
      for _, name in ipairs(g.list) do
        zones[#zones + 1] = { value = name, text = name }
        listed[lower(name)] = true
      end
    end
    -- picked names that aren't in the lists: subzones, or typed
    local first = true
    for _, v in ipairs(C.values(C.byId.zone, value)) do
      if not listed[lower(v)] then
        if first then out[#out + 1] = { title = true, text = "Also Picked" } first = false end
        out[#out + 1] = { value = v, text = v }
      end
    end
    for _, o in ipairs(zones) do out[#out + 1] = o end
    out[#out + 1] = { title = true, text = "Somewhere Else" }
    out[#out + 1] = { value = C.TYPE_NAME, text = "Type a Name...", plain = true }
    return out
  end,
  text = function(v) return v end,
  same = function(a, b) return lower(a) == lower(b) end,
  test = function(v, ctx)
    local s = lower(v):gsub("^%s+", ""):gsub("%s+$", "")
    if s == "" then return false end
    return s == lower(ctx.subzone) or IS.Biomes.namesZone(s, ctx.zone) or IS.Biomes.namesZone(s, ctx.parentZone)
  end,
})

local TIMES = { { value = "night", text = "Night" }, { value = "day", text = "Day" } }
add({
  id = "timeofday", label = "Time of Day", kind = "choice",
  options = function() return TIMES end,
  text = function(v) return textOf(TIMES, v) end,
  test = function(v, ctx) return (v == "night") == (ctx.night and true or false) end,
})

add({ id = "mounted",  label = "Mounted",              kind = "flag", test = function(_, ctx) return ctx.mounted end })
add({ id = "taxi",     label = "On a Flight Path",     kind = "flag", test = function(_, ctx) return ctx.taxi end })
add({ id = "resting",  label = "Resting",              kind = "flag", test = function(_, ctx) return ctx.resting end })
add({ id = "swimming", label = "Swimming",             kind = "flag", test = function(_, ctx) return ctx.swimming end })
add({ id = "fishing",  label = "Fishing Pole Equipped", kind = "flag", test = function(_, ctx) return ctx.fishing end })
add({ id = "pvp",      label = "PvP Flagged",          kind = "flag", test = function(_, ctx) return ctx.pvp end })

local GROUPS = {
  { value = "solo",  text = "Solo" },
  { value = "party", text = "Party" },
  { value = "raid",  text = "Raid Group" },
}
function C.groupName(v) return textOf(GROUPS, v) end
add({
  id = "group", label = "Group", kind = "choice",
  options = function() return GROUPS end,
  text = function(v) return textOf(GROUPS, v) end,
  test = function(v, ctx) return ctx.group == v end,
})

-- Talent spec (dual spec group), shown with its main tree.
local function specOptions()
  local out = {}
  for g = 1, IS.Specs.count() do
    out[#out + 1] = { value = g, text = IS.Specs.label(g) .. " - " .. IS:Set(g).name }
  end
  return out
end
add({
  id = "spec", label = "Talent Spec", kind = "choice",
  options = specOptions,
  text = function(v) return IS.Specs.label(v) end,
  test = function(v, ctx) return ctx.spec == v end,
})

-- The talent tree with the most points (works with plain respecs too).
add({
  id = "talenttree", label = "Talent Tree", kind = "choice",
  options = function()
    local out = {}
    for _, t in ipairs(IS.Specs.trees(IS.Specs.active())) do out[#out + 1] = { value = t.name, text = t.name } end
    return out
  end,
  text = function(v) return (v ~= "" and v) or "..." end,
  test = function(v, ctx) return ctx.tree ~= nil and lower(ctx.tree) == lower(v) end,
})

local function spellName(id)
  if C_Spell and C_Spell.GetSpellName then return C_Spell.GetSpellName(id) end
  if GetSpellInfo then return (GetSpellInfo(id)) end
end

-- Stance / form / aura index (0 = none), named from the class's own forms.
local function forms()
  local out = { { value = 0, text = "No Form" } }
  local n = GetNumShapeshiftForms and GetNumShapeshiftForms() or 0
  for i = 1, n do
    local _, _, _, spellId = GetShapeshiftFormInfo(i)
    local name = spellId and spellName(spellId) or nil
    out[#out + 1] = { value = i, text = name or ("Form " .. i) }
  end
  if n == 0 and class() == "SHAMAN" then
    out[#out + 1] = { value = "wolf", text = spellName(WOLF_SPELL) or "Ghost Wolf" }
  end
  return out
end
add({
  id = "form", label = "Form", kind = "choice",
  options = forms,
  text = function(v) return textOf(forms(), v) end,
  test = function(v, ctx)
    local f = ctx.form
    if v == f then return true end
    if type(f) ~= "number" or f == 0 then return false end
    -- a rogue's Vanish can be form 2: it's still Stealth
    if v == 1 and f == 2 then return class() == "ROGUE" end
    return v == "wolf" and class() == "SHAMAN"
  end,
})

-- Creature type names are the client's (English on an enUS client).
local CREATURE = {}
for _, n in ipairs({ "Undead", "Demon", "Beast", "Dragonkin", "Elemental", "Giant", "Humanoid", "Mechanical" }) do
  CREATURE[#CREATURE + 1] = { value = n, text = n }
end
add({
  id = "targettype", label = "Target Type", kind = "choice", multi = true,
  options = function() return CREATURE end,
  text = function(v) return v end,
  test = function(v, ctx) return ctx.targetType ~= nil and lower(ctx.targetType) == lower(v) end,
})

add({
  id = "nearbytype", label = "Enemy Nearby", kind = "choice", multi = true,
  options = function() return CREATURE end,
  text = function(v) return v end,
  test = function(v, ctx) return ctx.nearby ~= nil and ctx.nearby[lower(v)] == true end,
})

-- The dungeon or raid you're in has this creature type (Mobs.lua: built-in,
-- seen on nameplates, or fixed by you). Never true outside instances.
add({
  id = "instmobs", label = "Instance Mobs", kind = "choice", multi = true,
  options = function() return CREATURE end,
  text = function(v) return v end,
  test = function(v, ctx) return ctx.instMobs ~= nil and ctx.instMobs[lower(v)] == true end,
})

-- A herb, ore node or skinnable corpse in front of you (Gather.lua).
add({
  id = "gather", label = "Gathering", kind = "choice", multi = true,
  options = function()
    local out = {}
    for _, k in ipairs(IS.Gather.KINDS) do out[#out + 1] = { value = k.id, text = k.name } end
    return out
  end,
  text = function(v)
    for _, k in ipairs(IS.Gather.KINDS) do if k.id == v then return k.name end end
    return tostring(v)
  end,
  test = function(v, ctx) return ctx.gather ~= nil and ctx.gather[v] == true end,
})

add({
  id = "targetname", label = "Target Name", kind = "text",
  here = function() return UnitName and UnitName("target") or "" end,
  text = function(v) return v end,
  test = function(v, ctx) return ctx.targetName ~= nil and v ~= "" and lower(ctx.targetName) == lower(v) end,
})

----------------------------------------------------------------------
-- Evaluation
----------------------------------------------------------------------
function C.newCondition(typeId)
  local def = C.byId[typeId]
  if not def then return nil end
  -- no preset value: the player picks it ("Select...")
  local v
  if def.multi then v = {} elseif def.kind == "text" then v = "" end
  return { type = typeId, value = v, negate = false }
end

-- No value picked yet (flags need none).
function C.isBlank(def, v)
  if def.kind == "flag" then return false end
  if v == nil or v == "" then return true end
  return def.multi and #C.values(def, v) == 0 or false
end

-- A blank condition is never true, with or without Not, so a rule you're
-- still setting up doesn't swap anything.
function C.test(cond, ctx)
  local def = C.byId[cond.type]
  if not def or C.isBlank(def, cond.value) then return false end
  local r = false
  if def.multi then
    for _, v in ipairs(C.values(def, cond.value)) do
      local ok, hit = pcall(def.test, v, ctx)
      if ok and hit then r = true break end
    end
  else
    local ok, hit = pcall(def.test, cond.value, ctx)   -- flags have no value
    r = ok and hit and true or false
  end
  if cond.negate then return not r end
  return r
end

-- Conditions naming a place you can only be in one of: a dungeon or raid, or a
-- whole outdoor zone. (A subzone isn't one: it can be true with its zone.)
function C.isArea(c)
  local def = C.byId[c.type]
  if not def or c.negate or C.isBlank(def, c.value) then return false end
  if c.type == "instance" then return true end
  if c.type == "zone" then
    for _, v in ipairs(C.values(def, c.value)) do
      if IS.Biomes.isZone(v) then return true end
    end
  end
  return false
end

-- Is this condition an "or" to an earlier one? Only in Match All rules, where
-- two such places could never be true together.
function C.isOr(rule, index)
  local list = rule.conditions or {}
  if rule.match == "any" or not list[index] or not C.isArea(list[index]) then return false end
  for i = 1, index - 1 do
    if C.isArea(list[i]) then return true end
  end
  return false
end

-- A rule with no conditions never applies. Match All: every condition, except
-- that being in any one of the places listed is enough. One that isn't filled in
-- yet doesn't count, so adding a condition doesn't switch off a working rule.
function C.matches(rule, ctx)
  local list = rule.conditions or {}
  if #list == 0 then return false end
  if rule.match == "any" then
    for _, c in ipairs(list) do
      if C.test(c, ctx) then return true end
    end
    return false
  end
  local places, there, any = false, false, false
  for _, c in ipairs(list) do
    local def = C.byId[c.type]
    local blank = def ~= nil and C.isBlank(def, c.value)
    local hit = not blank and C.test(c, ctx)
    any = any or not blank
    if blank then
      -- still being set up
    elseif C.isArea(c) then
      places, there = true, there or hit
    elseif not hit then
      return false
    end
  end
  return any and (there or not places)
end

-- "Mounted", "Not Mounted", "Instance Type: Raid", "Instance: Not Molten Core".
function C.describe(cond)
  local def = C.byId[cond.type]
  if not def then return "?" end
  if def.kind == "flag" then
    return (cond.negate and "Not " or "") .. def.label
  end
  local v = C.isBlank(def, cond.value) and "(not set)" or C.valueList(def, cond.value)
  return def.label .. ": " .. (cond.negate and "Not " or "") .. v
end
