-- Trinkets.lua: the logic behind the on-screen trinket buttons (UI/Trinkets.lua
-- draws them): which trinkets you could wear instead, putting one on, waiting
-- out combat, cooldowns and keybinds.
--
-- A trinket picked here counts as a change by hand: with no rule on the slot it
-- becomes your normal trinket, and a rule that sets the slot leaves it alone
-- until that rule stops (Engine.onEquipChanged).
local _, IS = ...
IS = IS or {}

local T = {}
IS.Trinkets = T

local I, S, E = IS.Items, IS.Slots, IS.Engine

T.SLOTS = { 13, 14 }
T.GCD = 2             -- seconds: anything this short is the global cooldown
T.queued = {}         -- [inv] = item ref to put on once the game allows it
T.cds = {}            -- [item id] = { start, duration }: last cooldown we could read

local function now() return (GetTime and GetTime()) or 0 end
local function secret(v) return issecretvalue ~= nil and issecretvalue(v) and true or false end

function T.isTrinket(inv) return inv == 13 or inv == 14 end

-- Settings, per character: { glow, combatGlow, locked, scale, side, [13] = { on, key, x, y }, [14] = ... }
function T.opts()
  local c = IS.char
  c.trinkets = c.trinkets or {}
  local o = c.trinkets
  if o.glow == nil then o.glow = true end
  o.scale = o.scale or 1
  for _, inv in ipairs(T.SLOTS) do o[inv] = o[inv] or {} end
  return o
end

function T.isOn(inv) return T.opts()[inv].on and true or false end
function T.anyOn() return T.isOn(13) or T.isOn(14) end

----------------------------------------------------------------------
-- Choosing and wearing
----------------------------------------------------------------------
-- Trinkets in your bags, once per item + enchant.
function T.choices()
  local out, seen = {}, {}
  for _, e in ipairs(I.scan()) do
    if e.bag and not seen[e.key] and S.fits(I.equipLoc(e.link), 13) then
      seen[e.key] = true
      out[#out + 1] = e
    end
  end
  return out
end

-- Put a trinket from your bags in a slot. Returns "worn", "queued" or "missing".
function T.equip(inv, ref)
  if E.inCombat() or E.busy() then
    T.queued[inv] = ref
    return "queued"
  end
  T.queued[inv] = nil
  local bags = {}
  for _, e in ipairs(I.scan()) do if e.bag then bags[#bags + 1] = e end end
  local e = I.find(bags, ref, {})
  if not e then return "missing" end
  if I.bagLocked(e.bag, e.slot) or I.invLocked(inv) then
    T.queued[inv] = ref
    return "queued"
  end
  E.picked[inv] = ((GetTime and GetTime()) or 0) + 3
  E.touched[inv] = nil     -- this one is the player's choice, not a rule's swap
  if ClearCursor then ClearCursor() end
  I.pickupBag(e.bag, e.slot)
  EquipCursorItem(inv)
  if CursorHasItem and CursorHasItem() and ClearCursor then ClearCursor() end
  return "worn"
end

-- A click in the flyout. Picking the waiting trinket again cancels it.
function T.pick(inv, ref)
  if T.queued[inv] and I.sameRef(T.queued[inv], ref) then
    T.queued[inv] = nil
    return "cancelled"
  end
  -- one trinket can't wait for both slots
  local other = S.PAIR[inv]
  if T.queued[other] and I.sameRef(T.queued[other], ref) then T.queued[other] = nil end
  local r = T.equip(inv, ref)
  if r == "missing" then IS:Print("can't find " .. I.name(ref) .. " in your bags.") end
  return r
end

-- Put on what's waiting, if the game allows it now.
function T.flush()
  if next(T.queued) == nil or E.inCombat() or E.busy() then return end
  for _, inv in ipairs(T.SLOTS) do
    local ref = T.queued[inv]
    if ref and T.equip(inv, ref) == "missing" then
      IS:Print("can't find " .. I.name(ref) .. " in your bags any more.")
    end
  end
end

----------------------------------------------------------------------
-- Cooldowns
----------------------------------------------------------------------
-- Does the trinket have a Use: effect? (Passive ones never glow.)
local usable = {}
function T.onUse(id)
  if not id then return false end
  if usable[id] then return true end
  local fn = (C_Item and C_Item.GetItemSpell) or GetItemSpell
  if not fn then return false end
  local ok, name = pcall(fn, id)
  if ok and name then usable[id] = true return true end
  return false
end

-- A cooldown reading as plain numbers. The game can hide cooldowns from addons
-- in combat; then the last one we could read counts on.
local function clean(id, ok, start, dur)
  if not ok or secret(start) or secret(dur) then
    local c = T.cds[id]
    if c and c[1] + c[2] > now() then return c[1], c[2], true end
    return 0, 0, true
  end
  start, dur = tonumber(start) or 0, tonumber(dur) or 0
  if start <= 0 or dur <= T.GCD then
    T.cds[id] = nil
    return 0, 0, false
  end
  T.cds[id] = { start, dur }
  -- remember the longest one seen: shorter ones are the shared or equip cooldown
  IS.db.trinketCd = IS.db.trinketCd or {}
  if dur > (IS.db.trinketCd[id] or 0) then IS.db.trinketCd[id] = dur end
  return start, dur, false
end

-- What a worn trinket's button shows: { id, link, start, dur, left, onUse, ready, hidden }
-- into: a table to fill in instead of making a new one (the buttons ask 10 times a second).
function T.state(inv, into)
  local link = I.invLink(inv)
  local id = link and I.parse(link)
  local st = into or {}
  if not id then
    st.id, st.link, st.hidden, st.onUse, st.ready = nil, nil, nil, nil, nil
    st.left, st.start, st.dur = 0, 0, 0
    return st
  end
  local start, dur, hidden = clean(id, pcall(GetInventoryItemCooldown, "player", inv))
  local left = math.max(0, start + dur - now())
  local onUse = T.onUse(id)
  st.id, st.link, st.start, st.dur, st.left, st.hidden = id, link, start, dur, left, hidden
  st.onUse, st.ready = onUse, onUse and left <= 0
  return st
end

-- The same for a trinket in your bags.
function T.bagCooldown(e)
  local fn = (C_Container and C_Container.GetContainerItemCooldown) or GetContainerItemCooldown
  if not fn then return 0, 0 end
  local start, dur = clean(e.id, pcall(fn, e.bag, e.slot))
  return start, dur
end

-- You pressed a trinket. Only matters while the game hides cooldowns: start
-- counting from the length we know. The next real reading corrects it.
function T.pressed(inv)
  if UnitIsDeadOrGhost and UnitIsDeadOrGhost("player") then return end
  local st = T.state(inv)
  if not (st.hidden and st.ready) then return end
  local dur = IS.db.trinketCd and IS.db.trinketCd[st.id]
  if dur then T.cds[st.id] = { now(), dur } end
end

function T.glows(st)
  local o = T.opts()
  if not (o.glow and st.ready) then return false end
  return not o.combatGlow or E.inCombat()
end

function T.timeText(left)
  if left <= 0 then return "" end
  if left >= 3600 then return math.ceil(left / 3600) .. "h" end
  if left >= 60 then
    local s = math.ceil(left)
    return string.format("%d:%02d", math.floor(s / 60), s % 60)
  end
  return tostring(math.ceil(left))
end

----------------------------------------------------------------------
-- Keybinds
----------------------------------------------------------------------
local MODIFIER = { LSHIFT = true, RSHIFT = true, LCTRL = true, RCTRL = true, LALT = true, RALT = true,
                   LMETA = true, RMETA = true, UNKNOWN = true, PRINTSCREEN = true }
local MOUSE = { MiddleButton = "BUTTON3" }

-- A key or mouse button press -> binding text ("ALT-CTRL-SHIFT-F"), or nil if
-- it can't be bound (a modifier alone, left and right mouse).
function T.bindingOf(key)
  if not key or MODIFIER[key] or key == "LeftButton" or key == "RightButton" then return nil end
  key = MOUSE[key] or key:upper()
  if IsShiftKeyDown and IsShiftKeyDown() then key = "SHIFT-" .. key end
  if IsControlKeyDown and IsControlKeyDown() then key = "CTRL-" .. key end
  if IsAltKeyDown and IsAltKeyDown() then key = "ALT-" .. key end
  return key
end

-- Short form for the button's corner: "SHIFT-MOUSEWHEELUP" -> "sWU".
function T.shortKey(key)
  if not key then return "" end
  local mods = ""
  for _, m in ipairs({ { "ALT%-", "a" }, { "CTRL%-", "c" }, { "SHIFT%-", "s" } }) do
    local n
    key, n = key:gsub("^" .. m[1], "")
    if n > 0 then mods = mods .. m[2] end
  end
  key = key:gsub("MOUSEWHEELUP", "WU"):gsub("MOUSEWHEELDOWN", "WD"):gsub("^BUTTON", "M"):gsub("NUMPAD", "N"):gsub("SPACE", "Sp")
  return mods .. key
end

-- Save a slot's key (nil clears it). Returns the game action it takes over, if any.
function T.setKey(inv, key)
  local o = T.opts()
  local replaced
  if key then
    local other = o[S.PAIR[inv]]
    if other.key == key then other.key = nil end
    if IS.char.weapons and IS.char.weapons.key == key then IS.char.weapons.key = nil end
    local action = GetBindingAction and GetBindingAction(key)
    if action and action ~= "" then replaced = (GetBindingName and GetBindingName(action)) or action end
  end
  o[inv].key = key
  return replaced
end
