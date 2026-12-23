-- Weapons.lua: the logic behind the weapon button (UI/WeaponButton.lua draws it).
-- Two weapon sets, one for mana regen and one for healing. The button lights up
-- when it's time to swap; your click or key does the swap, because the game
-- doesn't let an addon change weapons in combat on its own.
--
-- Your current mana is hidden from addons. The game itself compares it with the
-- numbers you picked (a step curve) and hands back a glow strength we can pass
-- on but never read.
local _, IS = ...
IS = IS or {}

local W = {}
IS.Weapons = W

local I, S, E = IS.Items, IS.Slots, IS.Engine

local INNERVATE, EVOCATION = 29166, 12051
local EVOCATION_CD = 480
W.TRIGGER = 20        -- seconds the button stays lit after a listed spell (Innervate's length)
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

-- Settings, per character: { on, key, x, y, scale, locked, combatOnly, low, high,
-- evo, spells = { name }, regen = { mh, oh }, heal = { mh, oh } }
function W.opts()
  local c = IS.char
  c.weapons = c.weapons or {}
  local o = c.weapons
  o.scale, o.low, o.high, o.evo = o.scale or 1, o.low or 20, o.high or 50, o.evo or 40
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

-- What the button swaps to.
function W.target() return W.worn() == "regen" and "heal" or "regen" end

-- Is the set's main hand with you?
function W.carried(which)
  local ref = W.opts()[which].mh
  return ref ~= nil and I.find(I.scan(), ref, {}) ~= nil
end

function W.macro(which)
  local set = W.opts()[which]
  local mh = I.plainName(set.mh)
  if not mh then return nil end
  local text = "/equipslot 16 " .. mh
  local oh = set.oh and I.plainName(set.oh)
  if oh then text = text .. "\n/equipslot 17 " .. oh end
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

-- 1 or 0, possibly hidden: only ever hand this to SetAlpha.
local function manaStep(pct, above)
  local c = curve(pct, above)
  if c and UnitPowerPercent then
    local ok, v = pcall(UnitPowerPercent, "player", 0, false, c)
    if ok and type(v) == "number" then return v end
  end
  -- a client that shows mana
  local cur, max = UnitPower and UnitPower("player", 0), UnitPowerMax and UnitPowerMax("player", 0)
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

-- How strongly the button glows: 0, 1 or a hidden number for SetAlpha.
function W.glow(carried)
  local o = W.opts()
  if not W.ready() or carried == false then return 0 end
  if o.combatOnly and not E.inCombat() then return 0 end
  if UnitIsDeadOrGhost and UnitIsDeadOrGhost("player") then return 0 end
  -- swapping could cut off a channel such as Evocation
  if UnitChannelInfo and UnitChannelInfo("player") then return 0 end
  if W.worn() == "regen" then
    if W.triggered() then return 0 end      -- Innervate still running: keep the regen weapon
    return manaStep(o.high, true)
  end
  if W.triggered() then return 1 end
  local low = o.low
  if o.evo > low and W.evocationReady() then low = math.min(o.evo, o.high - 5) end
  return manaStep(low, false)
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
  W.litUntil = now() + W.TRIGGER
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
