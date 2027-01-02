-- Weapons.lua: the logic behind the weapon button (UI/WeaponButton.lua draws it).
-- Two weapon sets: "regen" is the situational one (spirit, mp5, a shield...) and
-- "heal" the normal one. Each lights the button up at a level you pick of your
-- mana, health, energy or rage; your click or key does the swap, because the
-- game doesn't let an addon change weapons in combat on its own.
--
-- Your current mana, health and so on are hidden from addons. The game itself
-- compares them with your numbers (a step curve) and hands back a glow strength
-- we can pass on but never read.
local _, IS = ...
IS = IS or {}

local W = {}
IS.Weapons = W

local I, S, E = IS.Items, IS.Slots, IS.Engine

local INNERVATE, EVOCATION = 29166, 12051
local EVOCATION_CD = 480
W.recent = {}         -- names of spells you cast this session, newest first

local function now() return (GetTime and GetTime()) or 0 end
local function secret(v) return issecretvalue ~= nil and issecretvalue(v) and true or false end

local function spellName(id)
  if C_Spell and C_Spell.GetSpellName then
    local ok, n = pcall(C_Spell.GetSpellName, id)
    if ok and type(n) == "string" and not secret(n) then return n end
  end
  if GetSpellInfo then
    local ok, n = pcall(GetSpellInfo, id)
    if ok and type(n) == "string" and not secret(n) then return n end
  end
end

local function class() return UnitClass and select(2, UnitClass("player")) end
function W.isMage() return class() == "MAGE" end

-- Settings, per character: { on, key, x, y, scale, locked, combatOnly,
-- low, high = { res, dir, pct } (when the regen / heal set lights up; pct is
-- plain points for energy, rage and focus), evo,
-- secs, spells = { name }, regen = { mh, oh }, heal = { mh, oh } }
function W.opts()
  local c = IS.char
  c.weapons = c.weapons or {}
  local o = c.weapons
  o.scale, o.evo, o.secs = o.scale or 1, o.evo or 40, o.secs or 20
  if type(o.low) ~= "table" then o.low = { res = "mana", dir = "below", pct = tonumber(o.low) or 20 } end   -- 0.15.0 had just a number
  if type(o.high) ~= "table" then o.high = { res = "mana", dir = "above", pct = tonumber(o.high) or 50 } end
  o.regen, o.heal = o.regen or {}, o.heal or {}
  if not o.spells then
    o.spells = {}
    if class() == "DRUID" then o.spells[1] = spellName(INNERVATE) or "Innervate" end
  end
  return o
end

----------------------------------------------------------------------
-- The two sets
----------------------------------------------------------------------
function W.other(which) return which == "regen" and "heal" or "regen" end
function W.isTwoHand(ref) return ref ~= nil and I.equipLoc(I.refItem(ref)) == "INVTYPE_2HWEAPON" end
function W.ready() local o = W.opts() return o.regen.mh ~= nil and o.heal.mh ~= nil end

-- hand: "mh" or "oh". Returns false if the other set already has this main hand.
function W.setItem(which, hand, ref)
  local set = W.opts()[which]
  if hand == "mh" then
    local o = W.opts()[W.other(which)].mh
    if ref and o and o.id == ref.id then return false end
    set.mh = ref
    if W.isTwoHand(ref) then set.oh = nil end
  elseif not W.isTwoHand(set.mh) then
    set.oh = ref
  end
  return true
end

-- Weapons you carry or wear that fit the slot, once per item + enchant.
function W.choices(inv)
  local out, seen = {}, {}
  for _, e in ipairs(I.scan()) do
    if not seen[e.key] and S.fits(I.equipLoc(e.link), inv) and not I.isFishingPole(e.link) then
      seen[e.key] = true
      out[#out + 1] = e
    end
  end
  return out
end

-- Which set is in your hands: "regen", "heal" or nil.
function W.worn()
  local id = I.parse(I.invLink(16))
  if not id then return nil end
  local o = W.opts()
  if o.regen.mh and o.regen.mh.id == id then return "regen" end
  if o.heal.mh and o.heal.mh.id == id then return "heal" end
end

-- Is this weapon with you, worn or in your bags?
function W.has(ref) return ref ~= nil and I.find(I.scan(), ref, {}) ~= nil end

-- Is the set's main hand with you?
function W.carried(which) return W.has(W.opts()[which].mh) end

-- What the button swaps to: the set you don't wear. Wearing neither, it's the
-- situational one, unless the normal one is the only one with you.
function W.target()
  local worn = W.worn()
  if worn then return W.other(worn) end
  return not W.carried("regen") and W.carried("heal") and "heal" or "regen"
end

-- Two copies of one weapon share a name, so "/equipslot 17 Sword" could take
-- either one, even the one in your other hand. Then the macro equips by bag
-- position ("/equipslot 17 <bag> <slot>"). A swap trades places, so the spot
-- stays right through swaps in combat; after combat it's read again.
local HAND = { mh = 16, oh = 17 }

local function copies(list, ref)
  local n = 0
  for _, e in ipairs(list) do if e.id == ref.id then n = n + 1 end end
  return n
end

-- A bag entry for ref: same item + enchant (exact), or only the same item.
-- Of several, the one with the poison (or oil) that hand had last time.
local function inBags(list, ref, used, exact, poison)
  local first
  for _, e in ipairs(list) do
    if e.bag and not used[e] and (exact and e.key == ref.key or not exact and e.id == ref.id) then
      if not poison or I.bagTempEnchant(e.bag, e.slot) == poison then return e end
      first = first or e
    end
  end
  return first
end

-- Remember the poison on each hand of the set you wear (kept after it wears off,
-- so a fresh coat of the same one counts).
function W.notePoisons()
  local which = W.worn()
  if not which then return end
  local set = W.opts()[which]
  set.poison = set.poison or {}
  for hand, inv in pairs(HAND) do
    local p = I.tempEnchant(inv)
    if p then set.poison[hand] = p end
  end
end

local function poisonOf(set, hand) return set.poison and set.poison[hand] end

local function spot(e) return e.bag .. " " .. e.slot end

-- { mh = "bag slot", oh = "bag slot" } for the set's hands that need it.
function W.spots(which, list)
  list = list or I.scan()
  local o = W.opts()
  local set, other = o[which], o[W.other(which)]
  local out, used = {}, {}
  for _, hand in ipairs({ "mh", "oh" }) do
    local ref = set[hand]
    if ref and copies(list, ref) > 1 then
      local worn = I.invLink(HAND[hand])
      if worn and I.key(worn) == ref.key then
        -- already in this hand: after the other set goes on, it sits where that set's weapon is now
        local oref = other[hand]
        local op = poisonOf(other, hand)
        local oe = oref and (inBags(list, oref, {}, true, op) or inBags(list, oref, {}, false, op))
        if oe then out[hand] = spot(oe) end
      else
        local p = poisonOf(set, hand)
        local e = inBags(list, ref, used, true, p) or inBags(list, ref, used, false, p)
        if e then used[e] = true out[hand] = spot(e) end
      end
    end
  end
  return out
end

function W.macro(which)
  local set = W.opts()[which]
  local mh = I.plainName(set.mh)
  if not mh then return nil end
  local at = W.spots(which)
  local text = "/equipslot 16 " .. (at.mh or mh)
  local oh = set.oh and I.plainName(set.oh)
  if oh then text = text .. "\n/equipslot 17 " .. (at.oh or oh) end
  return text
end

local function subType(ref)
  local fn = (C_Item and C_Item.GetItemInfoInstant) or GetItemInfoInstant
  if not fn or not ref then return nil end
  local ok, _, _, sub = pcall(fn, I.refItem(ref))
  if ok and type(sub) == "string" and sub ~= "" and not sub:find("[%[%];,:/]") then return sub end
end

-- A macro condition that tells which set is worn, for the click itself (our own
-- code can't run on it in combat). Only weapon types that tell the sets apart
-- count; two maces give "none" and the button goes by its last swap.
function W.detect()
  local o, parts = W.opts(), {}
  for _, which in ipairs({ "regen", "heal" }) do
    local mine, other = subType(o[which].mh), o[W.other(which)]
    if mine and mine ~= subType(other.mh) and mine ~= subType(other.oh) then
      parts[#parts + 1] = "[worn:" .. mine .. "] " .. which
    end
  end
  parts[#parts + 1] = "none"
  return table.concat(parts, "; ")
end

-- Runs inside the game's protected click: pick the set that isn't worn.
W.SNIPPET = [[
  if button ~= "LeftButton" then return end
  local worn = SecureCmdOptionParse(owner:GetAttribute("detect"))
  if worn ~= "regen" and worn ~= "heal" then worn = owner:GetAttribute("side") end
  local to = (worn == "regen") and "heal" or "regen"
  owner:SetAttribute("side", to)
  return to
]]

----------------------------------------------------------------------
-- When it lights up
----------------------------------------------------------------------
local curves = {}

-- 1 below pct (or 1 from pct up), else 0. The steps are repeated for a 0-1 and a
-- 0-100 scale, so it works whichever one the client uses.
function W.curvePoints(pct, above)
  local lo, hi = above and 0 or 1, above and 1 or 0
  return { { 0, lo }, { pct / 100, hi }, { 1.0001, lo }, { pct, hi } }
end

local function curve(pct, above)
  local key = (above and "a" or "b") .. pct
  if curves[key] == nil then
    curves[key] = false
    if C_CurveUtil and C_CurveUtil.CreateCurve and Enum and Enum.LuaCurveType then
      local ok, c = pcall(function()
        local c = C_CurveUtil.CreateCurve()
        c:SetType(Enum.LuaCurveType.Step)
        for _, p in ipairs(W.curvePoints(pct, above)) do c:AddPoint(p[1], p[2]) end
        return c
      end)
      if ok and c then curves[key] = c end
    end
  end
  return curves[key]
end

W.RESOURCES = {
  { value = "mana",   text = "Mana",   power = 0 },
  { value = "health", text = "Health" },
  { value = "energy", text = "Energy", power = 3, form = true, flat = true },
  { value = "rage",   text = "Rage",   power = 1, form = true, flat = true },
  { value = "focus",  text = "Focus",  power = 2, form = true, flat = true },
  { value = "auto",   text = "Current Bar" },      -- whatever your bar shows in this form
}
local RES = {}
for _, r in ipairs(W.RESOURCES) do RES[r.value] = r end
function W.resText(v) return (RES[v] or RES.mana).text end

local function barPower()
  local t = UnitPowerType and UnitPowerType("player")
  if type(t) == "number" and not secret(t) then return t end
end

-- "20%" for mana and health, "40" for energy, rage and focus (and "Current Bar",
-- which can be either)
function W.isFlat(res) return res == "auto" or (RES[res] or RES.mana).flat == true end
function W.numText(r) return r.pct .. (W.isFlat(r.res) and "" or "%") end
-- "mana below 20%", "energy below 40"
function W.ruleText(r) return W.resText(r.res):lower() .. " " .. r.dir .. " " .. W.numText(r) end

-- Points of a power as a percentage of its maximum (talents can raise that above
-- 100). Half a point less, so 40 itself never falls on the wrong side.
local function pointsToPct(points, power)
  local max = UnitPowerMax and UnitPowerMax("player", power)
  if type(max) ~= "number" or secret(max) or max <= 0 then max = 100 end
  return math.max(0.1, (points - 0.5) / max * 100)
end

-- Would both weapons ask for each other at the same level? Then it never goes dark.
function W.overlap()
  local a, b = W.opts().low, W.opts().high
  if a.res ~= b.res then return false end
  if a.dir == b.dir then return true end
  local below, above = a.dir == "below" and a or b, a.dir == "below" and b or a
  return below.pct > above.pct
end

function W.setPct(rule, v)
  v = tonumber(v)
  if not v then return false end
  rule.pct = math.max(1, math.min(W.isFlat(rule.res) and 100 or 99, math.floor(v + 0.5)))
  return true
end

-- Does the rule apply now? 1 or 0, possibly hidden: only ever hand this to SetAlpha.
local function step(rule, pct)
  local res, above = RES[rule.res] or RES.mana, rule.dir == "above"
  pct = pct or rule.pct
  local power = res.power
  if rule.res == "auto" then power = barPower() or 0 end
  -- energy and rage only mean something while your bar shows them (druid forms)
  if res.form then
    local bar = barPower()
    if bar and bar ~= power then return 0 end
  end
  if power and power ~= 0 then pct = pointsToPct(pct, power) end
  local c = curve(pct, above)
  if c then
    local ok, v
    if rule.res == "health" then
      if UnitHealthPercent then ok, v = pcall(UnitHealthPercent, "player", false, c) end
    elseif UnitPowerPercent then ok, v = pcall(UnitPowerPercent, "player", power, false, c) end
    if ok and type(v) == "number" then return v end
  end
  -- a client that shows the numbers
  local cur, max
  if rule.res == "health" then cur, max = UnitHealth and UnitHealth("player"), UnitHealthMax and UnitHealthMax("player")
  else cur, max = UnitPower and UnitPower("player", power), UnitPowerMax and UnitPowerMax("player", power) end
  if secret(cur) or secret(max) or type(cur) ~= "number" or type(max) ~= "number" or max <= 0 then return 0 end
  local below = cur / max < pct / 100
  return (above and not below or not above and below) and 1 or 0
end

-- Mage: is Evocation off cooldown? If the game hides cooldowns, count from your last cast.
function W.evocationReady()
  if not W.isMage() then return false end
  local known = IsPlayerSpell or IsSpellKnown
  if known then
    local ok, v = pcall(known, EVOCATION)
    if ok and not secret(v) and not v then return false end
  end
  if C_Spell and C_Spell.GetSpellCooldown then
    local ok, cd = pcall(C_Spell.GetSpellCooldown, EVOCATION)
    if ok and type(cd) == "table" and not secret(cd) and not secret(cd.startTime) and not secret(cd.duration)
        and type(cd.startTime) == "number" and type(cd.duration) == "number" then
      return cd.startTime == 0 or cd.duration <= 2 or cd.startTime + cd.duration <= now()
    end
  end
  return not W.evoAt or now() - W.evoAt >= EVOCATION_CD
end

function W.triggered() return W.litUntil ~= nil and now() < W.litUntil end

-- Mage with Evocation ready: the higher level to light up at, else nil.
function W.usesEvocation() local r = W.opts().low return W.isMage() and r.res == "mana" and r.dir == "below" end
function W.evoPct()
  local o, pct = W.opts(), W.opts().evo
  if o.high.res == "mana" and o.high.dir == "above" then pct = math.min(pct, o.high.pct) end
  return pct
end
function W.soonerPct()
  if not W.usesEvocation() or W.evoPct() <= W.opts().low.pct then return nil end
  return W.evocationReady() and W.evoPct() or nil
end

-- How strongly the button glows: 0, 1 or a hidden number for SetAlpha.
-- to: what it swaps to, if you know it (this runs 10 times a second).
function W.glow(carried, to)
  local o = W.opts()
  if not W.ready() or carried == false then return 0 end
  if o.combatOnly and not E.inCombat() then return 0 end
  if UnitIsDeadOrGhost and UnitIsDeadOrGhost("player") then return 0 end
  -- swapping could cut off a channel such as Evocation
  if UnitChannelInfo and UnitChannelInfo("player") then return 0 end
  if (to or W.target()) == "heal" then
    if W.triggered() then return 0 end      -- Innervate still running: keep the regen weapon
    return step(o.high)
  end
  if W.triggered() then return 1 end
  return step(o.low, W.soonerPct())
end

----------------------------------------------------------------------
-- Your spells
----------------------------------------------------------------------
local function norm(s) return (tostring(s or ""):lower():gsub("^%s+", ""):gsub("%s+$", "")) end

function W.spellIndex(name)
  for i, s in ipairs(W.opts().spells) do if norm(s) == norm(name) then return i end end
end
function W.addSpell(name)
  name = tostring(name or ""):gsub("^%s+", ""):gsub("%s+$", "")
  if name == "" or W.spellIndex(name) then return false end
  table.insert(W.opts().spells, name)
  return true
end
function W.removeSpell(name)
  local i = W.spellIndex(name)
  if i then table.remove(W.opts().spells, i) end
end

local sentTo
function W.onSent(target)
  sentTo = (type(target) == "string" and not secret(target) and target ~= "") and target or nil
end

function W.onCast(id)
  if secret(id) or type(id) ~= "number" then return end
  local name = spellName(id)
  if not name then return end
  if name == (spellName(EVOCATION) or "Evocation") then W.evoAt = now() end
  for i, n in ipairs(W.recent) do if n == name then table.remove(W.recent, i) break end end
  table.insert(W.recent, 1, name)
  W.recent[9] = nil
  if not W.spellIndex(name) then return end
  -- Innervate on someone else doesn't fill your mana
  if name == (spellName(INNERVATE) or "Innervate") and sentTo and UnitName then
    local me = UnitName("player")
    if me and norm(sentTo) ~= norm(me) and norm(sentTo):match("^[^%-]+") ~= norm(me) then return end
  end
  W.litUntil = now() + W.opts().secs
end

----------------------------------------------------------------------
-- Key
----------------------------------------------------------------------
-- nil clears it. Returns the game action it takes over, if any.
function W.setKey(key)
  local replaced
  if key then
    local t = IS.Trinkets.opts()
    for _, inv in ipairs(IS.Trinkets.SLOTS) do if t[inv].key == key then t[inv].key = nil end end
    local action = GetBindingAction and GetBindingAction(key)
    if action and action ~= "" then replaced = (GetBindingName and GetBindingName(action)) or action end
  end
  W.opts().key = key
  return replaced
end
