-- Tracking.lua: minimap tracking (hunters' Track Undead / Beasts..., Find Herbs,
-- Find Minerals). A rule can pick one; the engine switches to it.
-- Reads C_Minimap.GetTrackingInfo (as EllesmereUI and ForeverAuras do on Forever);
-- values can be secret, and those are skipped.
local _, IS = ...
IS = IS or {}

local T = {}
IS.Tracking = T

local function clean(v) return v ~= nil and not (issecretvalue and issecretvalue(v)) end

local function count()
  if C_Minimap and C_Minimap.GetNumTrackingTypes then
    local ok, n = pcall(C_Minimap.GetNumTrackingTypes)
    if ok and clean(n) then return n end
  elseif GetNumTrackingTypes then
    return GetNumTrackingTypes()
  end
  return 0
end

local function info(i)
  if C_Minimap and C_Minimap.GetTrackingInfo then
    local ok, r = pcall(C_Minimap.GetTrackingInfo, i)
    if ok and type(r) == "table" then return r end
  elseif GetTrackingInfo then
    local name, texture, active, kind, _, spellID = GetTrackingInfo(i)
    if name then return { name = name, texture = texture, active = active == true or active == 1, type = kind, spellID = spellID } end
  end
end

-- Spell trackings the character has: { index, id (spell id), name, icon, active }
function T.list()
  local out = {}
  for i = 1, count() do
    local r = info(i)
    if r and clean(r.spellID) and clean(r.name) and (r.type == nil or r.type == "spell") and r.spellID then
      out[#out + 1] = { index = i, id = r.spellID, name = r.name, icon = r.texture,
                        active = clean(r.active) and r.active and true or false }
    end
  end
  return out
end

function T.find(spellID)
  for _, e in ipairs(T.list()) do if e.id == spellID then return e end end
end

-- Name of a tracking spell, even one this character doesn't have.
function T.name(spellID)
  local e = T.find(spellID)
  if e then return e.name end
  if C_Spell and C_Spell.GetSpellName then
    local ok, n = pcall(C_Spell.GetSpellName, spellID)
    if ok and clean(n) and n then return n end
  end
  return "Tracking " .. tostring(spellID)
end

function T.icon(spellID)
  local e = T.find(spellID)
  if e and e.icon then return e.icon end
  if C_Spell and C_Spell.GetSpellTexture then
    local ok, tex = pcall(C_Spell.GetSpellTexture, spellID)
    if ok and clean(tex) then return tex end
  end
end

function T.isActive(spellID)
  local e = T.find(spellID)
  return e and e.active or false
end

function T.canSet() return C_Minimap ~= nil and C_Minimap.SetTracking ~= nil end

-- Switch to a tracking. Returns true if asked of the game.
function T.set(spellID)
  local e = T.find(spellID)
  if not e or e.active then return false end
  if not T.canSet() then return false end
  local ok = pcall(C_Minimap.SetTracking, e.index, true)
  return ok
end
