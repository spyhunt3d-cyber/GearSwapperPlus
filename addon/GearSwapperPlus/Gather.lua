-- Gather.lua: the gathering node or skinnable corpse in front of you, and the
-- profession level it needs.
--
-- The game's interact-key soft targeting picks the nearest node or corpse as
-- the unit "softinteract" (fired as PLAYER_SOFT_INTERACT_CHANGED); its tooltip
-- says "Requires Mining 65" and so on. GearSwapper+ only reads that target and
-- never changes the soft-target settings (changing them is what broke
-- self-cast for other addons). With soft targeting off, the node under the
-- mouse is used instead.
local _, IS = ...
IS = IS or {}

local G = {}
IS.Gather = G

G.HOLD = 8                       -- seconds a node counts after you lose sight of it
G.KINDS = {
  { id = "herb", name = "Herb", skill = "Herbalism" },
  { id = "ore",  name = "Ore",  skill = "Mining" },
  { id = "skin", name = "Skinnable", skill = "Skinning" },
}
local BY_SKILL = {}
for _, k in ipairs(G.KINDS) do BY_SKILL[k.skill:lower()] = k end

G.lastSeen = {}                  -- kind id -> time last seen
G.rev = 0                        -- goes up when a kind joins or leaves G.lastSeen
G.node = nil                     -- { kind, name, skill, level, seen }

local function now() return GetTime and GetTime() or 0 end

local function safe(fn, ...)
  if not fn then return nil end
  local ok, v = pcall(fn, ...)
  if not ok or (issecretvalue and issecretvalue(v)) then return nil end
  return v
end

-- Tooltip lines of a unit token (nodes are units under soft targeting).
local function lines(unit)
  local out = {}
  local data = C_TooltipInfo and C_TooltipInfo.GetUnit and safe(C_TooltipInfo.GetUnit, unit)
  for _, l in ipairs(type(data) == "table" and data.lines or {}) do
    local t = l.leftText
    if type(t) == "string" and not (issecretvalue and issecretvalue(t)) then out[#out + 1] = t end
  end
  return out
end

-- "Requires Mining 65", "Requires Herbalism (150)", "Skinnable".
function G.parse(textLines)
  for _, t in ipairs(textLines) do
    local skill, level = t:match("Requires%s+(%a+)%s*%(?(%d*)%)?")
    local kind = skill and BY_SKILL[skill:lower()]
    if kind then return kind, tonumber(level) end
    if (UNIT_SKINNABLE_LEATHER and t == UNIT_SKINNABLE_LEATHER) or t == "Skinnable" then return BY_SKILL.skinning, nil end
    if UNIT_SKINNABLE_ROCK and t == UNIT_SKINNABLE_ROCK then return BY_SKILL.mining, nil end
    if UNIT_SKINNABLE_HERB and t == UNIT_SKINNABLE_HERB then return BY_SKILL.herbalism, nil end
  end
end

-- Is the game's interact-key soft targeting on? (nil = can't tell)
function G.softTargetOn()
  local get = (C_CVar and C_CVar.GetCVar) or GetCVar
  local v = tonumber(safe(get, "SoftTargetInteract"))
  if v == nil then return nil end
  return v > 0
end

local function look(unit)
  if not safe(UnitExists, unit) then return nil end
  local kind, level = G.parse(lines(unit))
  if not kind then return nil end
  return { kind = kind.id, kindName = kind.name, skill = kind.skill, level = level,
           name = safe(UnitName, unit) or kind.name, seen = now() }
end

-- Look now and bring G.lastSeen up to date; returns G.rev.
function G.sweep()
  local t = now()
  local node = look("softinteract") or look("mouseover")
  if node then
    G.node = node
    if not G.lastSeen[node.kind] then G.rev = G.rev + 1 end
    G.lastSeen[node.kind] = t
  elseif G.node and t - G.node.seen > G.HOLD then
    G.node = nil
  end
  for kind, seen in pairs(G.lastSeen) do
    if t - seen > G.HOLD then
      G.lastSeen[kind] = nil
      G.rev = G.rev + 1
    end
  end
  return G.rev
end

-- Scan now; returns the set of kinds near you (held G.HOLD seconds).
function G.scan()
  G.sweep()
  local set = {}
  for kind in pairs(G.lastSeen) do set[kind] = true end
  return set
end

-- "Copper Vein (Requires Mining 1)"
function G.describe(node)
  node = node or G.node
  if not node then return nil end
  local need = node.skill .. (node.level and (" " .. node.level) or "")
  return string.format("%s (Requires %s)", tostring(node.name), need)
end

function G.key(set)
  local list = {}
  for k in pairs(set or {}) do list[#list + 1] = k end
  table.sort(list)
  return table.concat(list, ",")
end
