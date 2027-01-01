-- Engine.lua: decide what each slot should hold, and swap it.
--
-- Each slot goes to the first active rule (top of the list) that sets it.
-- A slot no active rule sets goes back to the normal gear: the set of the
-- active talent spec (IS:BaseSlots(), see Specs.lua).
-- The normal gear follows the player: equip something by hand in a slot no
-- rule controls and that becomes the normal item for that slot. Equip something
-- by hand in a slot a rule controls and the addon leaves that slot alone until
-- the rules for it change.
--
-- An addon can't change gear in combat, so every swap waits for combat to end.
-- Weapons too: the game only lets the player's own key press or macro swap those
-- (tested in game, Dec 2026: ADDON_ACTION_BLOCKED).
local _, IS = ...
IS = IS or {}

local E = {}
IS.Engine = E

local S, I, Cond = IS.Slots, IS.Items, IS.Conditions

local TOUCH_WINDOW = 3   -- seconds: equipment changes in a slot we just moved are ours
local MAX_TRIES = 3      -- quick attempts per slot and item (a loading screen or lag can eat them all)
local MISSING_FOR = 5    -- seconds an item has to stay gone before we say so
local RETRIES = 5        -- then this many more, 10, 20, 40... seconds apart, until things change

E.touched = {}   -- [inv] = time until which changes there are our own
E.override = {}  -- [inv] = id of the rule the player overrode by hand
E.away = false   -- behind a loading screen: the game can't tell what you wear or carry
E.missAt = {}    -- [item key] = when it was first not found (E.apply)
E.tries = {}     -- [inv] = { key = ..., n = ... }
E.warned = {}    -- messages already shown this session
E.missing = {}   -- [inv] = item ref we couldn't find
E.claims = {}    -- [inv] = { item = ref, rule = rule }
E.active = {}    -- rules that apply now
E.want = {}
E.held = 0       -- swaps waiting for combat to end
E.approved = {}  -- [rule id] = true: an Ask First rule you said yes to (until it stops)
E.skipped = {}   -- [rule id] = true: an Ask First rule you skipped (until it stops)
E.asking = {}    -- [rule id] = { rule, items = { {inv, item} }, tracking }: waiting for a click
E.readyAt = math.huge

local function now() return (GetTime and GetTime()) or 0 end

local function inCombat()
  return ((InCombatLockdown and InCombatLockdown()) or (UnitAffectingCombat and UnitAffectingCombat("player"))) and true or false
end

local function busy()
  if UnitIsDeadOrGhost and UnitIsDeadOrGhost("player") then return "dead" end
  if CursorHasItem and CursorHasItem() then return "cursor" end
  if (UnitCastingInfo and UnitCastingInfo("player")) or (UnitChannelInfo and UnitChannelInfo("player")) then return "casting" end
  return nil
end

E.inCombat, E.busy = inCombat, busy

local function warnOnce(id, msg)
  if E.warned[id] then return end
  E.warned[id] = true
  IS:Print(msg)
  return true
end

-- "Is it in the bank?" out loud. Your own recording: Sounds\bank.mp3 (or
-- bank.ogg) in the addon folder. Several items gone at once = one voice line.
E.VOICE = { "Interface\\AddOns\\GearSwapperPlus\\Sounds\\bank.mp3",
            "Interface\\AddOns\\GearSwapperPlus\\Sounds\\bank.ogg" }
E.VOICE_GAP = 10   -- seconds between two voice lines
E.voiceAt = -math.huge

function E.voiceOn()
  return not (IS.db and IS.db.bankVoice == false)
end

-- force: play even if it's off or just played (the test command)
function E.sayMissing(force)
  if not force and (not E.voiceOn() or now() - E.voiceAt < E.VOICE_GAP) then return false end
  if not PlaySoundFile then return false end
  E.voiceAt = now()
  for _, path in ipairs(E.VOICE) do
    local ok, willPlay = pcall(PlaySoundFile, path, "Master")
    if ok and willPlay then return true end
  end
  return false
end

----------------------------------------------------------------------
-- Other addons that change gear with your talents (OneForAll's gear sets and
-- others). Their swap isn't the player's choice: taking it for one used to save
-- their gear over the talent set. So for a few seconds after a spec change, gear
-- we didn't move ourselves is put back, and the set stays as it was.
----------------------------------------------------------------------
local SETTLE, SETTLE_MORE, SETTLE_MAX = 4, 3, 15   -- seconds: after the change, after each of their swaps, at most
local MAX_WINS = 3   -- their gear came back this often after ours was on: stop fighting over the slot
E.settle = nil       -- { spec, till, max, guard, wins = { [inv .. ":" .. item key] = n } }
E.yielded = {}       -- [inv] = key of the item we stopped putting on there
E.picked = {}        -- [inv] = time until which a change there is your click on one of our buttons

-- Notice a spec change right away, before anyone's swap is reported.
function E.noteSpec()
  if not IS.char or not E.spec then return end
  local spec = IS.Specs.active()
  if spec == (E.settle and E.settle.spec or E.spec) then return end
  local set, t = IS.char.sets[spec], now()
  -- a spec without a set yet starts as what you end up wearing, so nothing to guard
  E.settle = { spec = spec, till = t + SETTLE, max = t + SETTLE_MAX, guard = (set and set.init) and true or false, wins = {} }
  E.yielded, E.picked, E.otherAddon = {}, {}, nil
end

local function settling()
  local s = E.settle
  return s ~= nil and s.guard and now() < s.till
end
E.settling = settling

-- Which addon is moving gear just now? Only looked at right after a spec change, for the message.
local function whoMoved()
  if not IS.char then return end
  E.noteSpec()
  if not settling() or not debugstack then return end
  local ok, stack = pcall(debugstack, 3)
  local name = ok and type(stack) == "string" and stack:match("AddOns[/\\]([^/\\]+)[/\\]")
  if name and name ~= "GearSwapperPlus" then E.otherAddon = name end
end
if hooksecurefunc then
  for _, h in ipairs({ { _G, "EquipItemByName" }, { _G, "EquipCursorItem" }, { _G, "PickupInventoryItem" }, { _G, "UseContainerItem" },
    { C_Item, "EquipItemByName" }, { C_Container, "UseContainerItem" }, { C_EquipmentSet, "UseEquipmentSet" } }) do
    if type(h[1]) == "table" and type(h[1][h[2]]) == "function" then pcall(hooksecurefunc, h[1], h[2], whoMoved) end
  end
end

local function otherName()
  return E.otherAddon or "Another addon"
end

----------------------------------------------------------------------
-- What should be worn
----------------------------------------------------------------------
function E.resolve(ctx)
  local claims, active = {}, {}
  -- Birthday Suit: what can lose durability stays off, over everything else
  if IS.char.naked then
    local pseudo = { id = "naked", name = "Birthday Suit", naked = true }
    active[#active + 1] = pseudo
    for inv in pairs(IS.char.naked) do
      if S.byId[inv] then claims[inv] = { item = { empty = true }, rule = pseudo } end
    end
  end
  -- an outfit put on by hand wins over every rule
  local worn = IS.char.wearing and IS.Rules.getOutfit(IS.char.wearing)
  if worn then
    local pseudo = { id = "outfit:" .. worn.id, name = worn.name .. " (worn by hand)", outfitWorn = worn.id }
    active[#active + 1] = pseudo
    for inv, ref in pairs(worn.slots) do
      if S.byId[inv] and claims[inv] == nil then claims[inv] = { item = ref, rule = pseudo } end
    end
  end
  for _, rule in ipairs(IS.char.rules) do
    if rule.enabled ~= false and Cond.matches(rule, ctx) then
      active[#active + 1] = rule
      for inv, ref in pairs(IS.Rules.ruleSlots(rule)) do
        if claims[inv] == nil and S.byId[inv] then
          claims[inv] = { item = ref, rule = rule }
        end
      end
    end
  end
  return claims, active
end

function E.plan(claims)
  local want = {}
  local base = IS:BaseSlots()
  for _, inv in ipairs(S.ORDER) do
    local c = claims[inv]
    if E.override[inv] and not (c and c.rule.id == E.override[inv]) then
      E.override[inv] = nil
    end
    if c then
      if not E.override[inv] then want[inv] = { item = c.item, rule = c.rule } end
    else
      local b = base[inv]
      if b then want[inv] = { item = b } end
    end
    local w = want[inv]
    if w and E.yielded[inv] and E.yielded[inv] == (w.item.empty and "empty" or w.item.key) then want[inv] = nil end
  end
  -- A two-hander in the main hand wins over anything for the off hand.
  local mh = want[16]
  if mh and not mh.item.empty and I.equipLoc(I.refItem(mh.item)) == "INVTYPE_2HWEAPON" then
    want[17] = nil
  end
  return want
end

----------------------------------------------------------------------
-- Ask First
----------------------------------------------------------------------
-- true if this rule's changes wait for the player's click
function E.waiting(rule)
  return rule ~= nil and rule.ask == true and not E.approved[rule.id]
end

local function askEntry(rule)
  if E.skipped[rule.id] then return nil end
  local a = E.asking[rule.id]
  if not a then
    a = { rule = rule, items = {} }
    E.asking[rule.id] = a
  end
  return a
end

function E.approve(id)
  E.approved[id] = true
  E.skipped[id] = nil
  E.asking[id] = nil
  E.trackTried = nil
  E.schedule(0)
  IS:Fire("STATE")
end

function E.skip(id)
  E.skipped[id] = true
  E.asking[id] = nil
  IS:Fire("STATE")
end

-- forget answers for rules that stopped applying
local function pruneAnswers(active)
  local live = {}
  for _, r in ipairs(active) do live[r.id] = true end
  for id in pairs(E.approved) do if not live[id] then E.approved[id] = nil end end
  for id in pairs(E.skipped) do if not live[id] then E.skipped[id] = nil end end
end

----------------------------------------------------------------------
-- Tracking: the top active rule that picks one wins
----------------------------------------------------------------------
function E.applyTracking(active)
  local T = IS.Tracking
  if not T then return end
  local rule
  for _, r in ipairs(active) do
    if r.tracking then rule = r break end
  end
  if not rule then return end
  if not T.find(rule.tracking) then
    warnOnce("track:none:" .. tostring(rule.tracking), rule.name .. ": this character doesn't have " .. T.name(rule.tracking) .. ".")
    return
  end
  if T.isActive(rule.tracking) then return end
  if E.waiting(rule) then
    local a = askEntry(rule)
    if a then a.tracking = rule.tracking end
    return
  end
  if IS.char.paused then return end
  local key = tostring(E.fp) .. ":" .. tostring(rule.id) .. ":" .. tostring(rule.tracking)
  if E.trackTried == key then return end
  E.trackTried = key
  if not T.canSet() then
    warnOnce("track:api", "this game client doesn't let addons change tracking, so " .. T.name(rule.tracking) .. " has to be picked by hand.")
    return
  end
  if T.set(rule.tracking) and not IS.char.quiet then
    IS:Print(rule.name .. ": " .. T.name(rule.tracking) .. ".")
  end
end

----------------------------------------------------------------------
-- Swapping
----------------------------------------------------------------------
local function touch(inv, t)
  E.touched[inv] = t
  -- a main hand change can move the off hand and back (two-handers)
  if inv == 16 then E.touched[17] = t elseif inv == 17 then E.touched[16] = t end
end

-- Quick attempts didn't work: try once more after a while, each wait twice as long.
function E.retryLater(t)
  local wait = 10 * 2 ^ math.max(0, t.n - MAX_TRIES)
  t.at = now() + wait
  if C_Timer and C_Timer.After then C_Timer.After(wait + 0.1, function() E.schedule(0) end) end
end

-- Issue one move. Returns true if the move was sent.
function E.move(inv, w, taken)
  if ClearCursor then ClearCursor() end
  local t = now() + TOUCH_WINDOW
  if w.item.empty then
    local bag, slot = I.freeSlot(taken)
    if not bag then
      warnOnce("bags", "no free bag space to take off your " .. S.name(inv) .. ".")
      return false
    end
    taken[bag .. ":" .. slot] = true
    touch(inv, t)
    PickupInventoryItem(inv)
    I.pickupBag(bag, slot)
  elseif w.loc.inv then
    touch(inv, t)
    touch(w.loc.inv, t)
    PickupInventoryItem(w.loc.inv)
    PickupInventoryItem(inv)
  else
    touch(inv, t)
    I.pickupBag(w.loc.bag, w.loc.slot)
    EquipCursorItem(inv)
  end
  if CursorHasItem and CursorHasItem() and ClearCursor then ClearCursor() end
  return true
end

local function locked(inv, w)
  if I.invLocked(inv) then return true end
  local loc = w.loc
  if not loc then return false end
  if loc.inv then return I.invLocked(loc.inv) end
  return I.bagLocked(loc.bag, loc.slot)
end

-- Why an active rule's gear isn't on, for the window. Returns
-- "rule", rule, slots: a higher rule (or an outfit worn by hand) sets them too
-- "hand", nil, slots: you changed them by hand while the rule was on
function E.blocked(rule)
  local on = false
  for _, r in ipairs(E.active) do if r == rule then on = true end end
  if not on then return nil end
  local mine = IS.Rules.ruleSlots(rule)
  local byRule, first, byHand = {}, nil, {}
  for _, s in ipairs(S.LIST) do
    local ref, c = mine[s.id], E.claims[s.id]
    if ref and c and c.rule ~= rule then
      if not I.sameRef(ref, c.item) then byRule[c.rule] = byRule[c.rule] or {} table.insert(byRule[c.rule], s.id) end
    elseif ref and c and E.override[s.id] == rule.id then
      byHand[#byHand + 1] = s.id
    end
  end
  for _, r in ipairs(E.active) do
    if byRule[r] then first = r break end   -- the highest one
  end
  if first then return "rule", first, byRule[first] end
  if #byHand > 0 then return "hand", nil, byHand end
end

-- Forget what was changed by hand in a rule's slots: the rule's gear goes on.
function E.clearHand(rule)
  for inv, id in pairs(E.override) do if id == rule.id then E.override[inv] = nil end end
  E.schedule(0)
end

-- Work out where each wanted item is, then move what's wrong.
-- Returns: moves sent, swaps held for combat, swaps held for other reasons.
function E.apply(want)
  E.asking = {}
  E.recheck = false
  local list = I.scan()
  if #list == 0 then
    -- not one item on you or in your bags: the game isn't ready to say (a loading
    -- screen, or just after one). Look again instead of calling all of it lost.
    for _, w in pairs(want) do if not w.item.empty then return 0, 0, 1 end end
  end
  local used, byInv = {}, {}
  for _, e in ipairs(list) do
    if e.inv then byInv[e.inv] = e end
  end
  E.missing = {}
  local missAt = {}

  -- Rule slots pick their items first, then normal gear takes what's left.
  for pass = 1, 2 do
    local ruleTurn = (pass == 1)
    -- 1. slots that already hold exactly the right item keep it
    for _, inv in ipairs(S.ORDER) do
      local w = want[inv]
      if w and (w.rule ~= nil) == ruleTurn then
        local cur = byInv[inv]
        if w.item.empty then
          if not cur then w.done = true end
        elseif cur and not used[cur] and cur.key == w.item.key then
          w.done = true
          used[cur] = true
        end
      end
    end
    -- 2. find the rest (same item and enchant first, then the same item)
    for _, inv in ipairs(S.ORDER) do
      local w = want[inv]
      if w and (w.rule ~= nil) == ruleTurn and not w.done and not w.item.empty then
        local e = I.find(list, w.item, used, inv)
        if e then
          used[e] = true
          if e.inv == inv then w.done = true else w.loc = e end
        elseif I.find(list, w.item, {}, inv) then
          w.skip = true   -- a rule is using it in another slot; leave this one
        else
          E.missing[inv] = w.item
          -- one look isn't proof: an item can be unreadable for a moment
          local key = tostring(w.item.key)
          missAt[key] = E.missAt[key] or now()
          if now() - missAt[key] >= MISSING_FOR then
            local who = w.rule and w.rule.name or IS:Set().name
            if warnOnce("missing:" .. key,
              "can't find " .. I.name(w.item) .. " (" .. who .. ", " .. S.name(inv) .. "). Is it in the bank?") then
              E.sayMissing()
            end
          else
            E.recheck = true
          end
        end
      end
    end
  end

  E.missAt = missAt
  for inv, w in pairs(want) do
    if w.done then
      if E.tries[inv] and E.settle and now() < E.settle.max then   -- our swap landed
        local k = inv .. ":" .. tostring(E.tries[inv].key)
        E.settle.wins[k] = (E.settle.wins[k] or 0) + 1
      end
      E.tries[inv] = nil
    end
  end

  if IS.char.paused then return 0, 0, 0 end
  local why = busy()
  if why then return 0, 0, 1 end

  local combat = inCombat()
  local cur16 = byInv[16]
  local twoHandNow = cur16 and I.equipLoc(cur16.link) == "INVTYPE_2HWEAPON"
  local mhPending = want[16] and not want[16].done
  local taken, did, heldCombat, held = {}, 0, 0, 0
  local said = {}
  local moved = {}   -- equipped slots changed this pass: the next pass re-scans them

  for _, inv in ipairs(S.ORDER) do
    local w = want[inv]
    if w and not w.done and (w.item.empty or w.loc) and E.waiting(w.rule) then
      local a = askEntry(w.rule)   -- Ask First: wait for the click
      if a then
        a.items[#a.items + 1] = { inv = inv, item = w.item }
        a.gear = true
      end
    elseif w and not w.done and (moved[inv] or (w.loc and w.loc.inv and moved[w.loc.inv])) then
      held = held + 1
    elseif w and not w.done and (w.item.empty or w.loc) then
      local key = w.item.empty and "empty" or w.item.key
      local t = E.tries[inv]
      if t and t.key == key and t.n >= MAX_TRIES and now() < (t.at or 0) then
        -- waiting for the next retry (E.retryLater)
      elseif t and t.key == key and t.n >= MAX_TRIES and not t.at then
        E.retryLater(t)
      elseif t and t.key == key and t.n >= MAX_TRIES + RETRIES then
        warnOnce("stuck:" .. inv .. ":" .. key, "couldn't put " .. I.name(w.item) .. " in " .. S.name(inv) .. ". Trying again when something changes.")
      elseif combat then
        heldCombat = heldCombat + 1
      elseif settling() and (E.settle.wins[inv .. ":" .. tostring(key)] or 0) >= MAX_WINS then
        E.yielded[inv] = key
        warnOnce("fight:" .. otherName(), otherName() .. " keeps putting its own gear on when you switch specs (" .. S.name(inv)
          .. "), so that stays on for now. Your saved set hasn't changed. To use GearSwapper+'s sets, turn off gear switching in the other addon.")
      elseif inv == 17 and mhPending and twoHandNow then
        held = held + 1           -- swap the two-hander out first
      elseif locked(inv, w) then
        held = held + 1
      elseif E.move(inv, w, taken) then
        did = did + 1
        moved[inv] = true
        if w.loc and w.loc.inv then moved[w.loc.inv] = true end
        if not t or t.key ~= key then t = { key = key, n = 0 } E.tries[inv] = t end
        t.n = t.n + 1
        if t.n > MAX_TRIES then E.retryLater(t) end
        if t.n == 1 and not w.item.empty then
          local who = w.rule and w.rule.name or IS:Set().name
          said[who] = said[who] or {}
          table.insert(said[who], I.name(w.item))
        end
      end
    end
  end

  if not IS.char.quiet then
    for who, items in pairs(said) do
      IS:Print(who .. ": " .. table.concat(items, " "))
    end
  end
  if heldCombat > 0 then
    warnOnce("combat:" .. tostring(E.fp), heldCombat .. (heldCombat == 1 and " swap waits" or " swaps wait") .. " until combat ends.")
  end
  return did, heldCombat, held
end

----------------------------------------------------------------------
-- Update loop
----------------------------------------------------------------------
function E.update()
  E.pending = false
  if not IS.char or E.away then return end
  E.noteSpec()
  local ctx = Cond.context()
  local fp = Cond.fingerprint(ctx)
  if fp ~= E.fp then
    E.fp = fp
    E.tries = {}
  end
  if E.spec and ctx.spec ~= E.spec then E.onSpec(ctx.spec) end
  E.spec = ctx.spec
  local claims, active = E.resolve(ctx)
  E.ctx, E.claims, E.active = ctx, claims, active
  pruneAnswers(active)
  local want = E.plan(claims)
  E.want = want
  local did, heldCombat, held = E.apply(want)
  E.held = heldCombat
  if heldCombat > 0 and settling() then E.settle.held = true end   -- both addons swap when combat ends
  E.applyTracking(active)
  IS:Fire("STATE")
  if did > 0 then
    E.schedule(0.5)        -- check the result, finish multi-step swaps
  elseif held > 0 then
    E.schedule(1)          -- locked items, casting, dead: try again shortly
  elseif E.recheck then
    E.schedule(MISSING_FOR + 0.1)
  end
end

function E.schedule(delay)
  if E.pending then return end
  E.pending = true
  if C_Timer and C_Timer.After then
    C_Timer.After(delay or 0.2, E.update)
  else
    E.update()
  end
end

-- Cheap check run often: only does work when the situation changed. Building the
-- whole snapshot leaves tables behind for the game to clean up, so while the
-- game's own values stay the same it's skipped, apart from a full look every
-- FULL_LOOK seconds for anything those values don't show.
-- E.calm: the E.fp the last full look agreed with.
local FULL_LOOK = 5
function E.tick()
  if not IS.char or E.away then return end
  local changed = Cond.changed()
  local t = now()
  if not changed and E.fp and E.calm == E.fp and t < (E.fullAt or 0) then return end
  if Cond.fingerprint(Cond.context()) == E.fp then
    E.calm, E.fullAt = E.fp, t + FULL_LOOK
  else
    E.calm = nil
    E.schedule(0)
  end
end

-- Does a rule go by the fishing pole in your hand?
local function byPole(rule)
  for _, c in ipairs(rule.conditions or {}) do
    if c.type == "fishing" then return true end
  end
  return false
end

-- A two-handed pole pushes the off hand into your bags. That isn't a choice to
-- wear nothing there, so the normal off hand is kept and comes back with your
-- weapon. The two slots can report in either order. Returns true if handled.
local function poleOffHand(inv, link)
  local base = IS:BaseSlots()
  if inv == 17 and not link then
    if I.isFishingPole(I.invLink(16)) then return true end
    E.dropped = { ref = base[17], t = now() }
  elseif inv == 16 and I.isFishingPole(link) and E.dropped and now() - E.dropped.t < 1 then
    base[17] = E.dropped.ref
    E.dropped = nil
  end
  return false
end

-- The player (not us) changed a slot.
function E.onEquipChanged(inv)
  if not IS.char or not S.byId[inv] or E.away then return end
  E.noteSpec()
  if now() < E.readyAt or (E.touched[inv] or 0) > now() then
    E.schedule(0.3)
    return
  end
  local link = I.invLink(inv)
  if settling() and (E.picked[inv] or 0) <= now() then
    -- another addon's swap for the new spec: keep our set and put it back on
    E.settle.till = math.min(E.settle.max, math.max(E.settle.till, now() + SETTLE_MORE))
    E.tries[inv] = nil
    local b = IS:BaseSlots()[inv]
    if b and not E.claims[inv] and not I.sameRef(I.ref(link), b) and not IS.char.quiet and not IS.char.paused then
      warnOnce("other:" .. otherName(), otherName() .. " also changed your gear when you switched specs. Putting \"" .. IS:Set().name
        .. "\" back on. To stop the double swap, turn off gear switching in the other addon.")
    end
    E.schedule(0.5)
    return
  end
  E.yielded[inv] = nil
  local c = E.claims[inv]
  if c then
    if not I.sameRef(I.ref(link), c.item) then
      E.override[inv] = c.rule.id
      -- putting the pole away ends the rule: this weapon is the normal one then
      if inv == 16 and byPole(c.rule) then IS:BaseSlots()[inv] = I.ref(link) end
    end
  elseif not poleOffHand(inv, link) then
    IS:BaseSlots()[inv] = I.ref(link)
    IS:Fire("BASE")
  end
  E.schedule(0.3)
end

-- Save what's worn as a spec's normal set (default: the active spec), except
-- slots an active rule sets right now (only skipped for the active spec).
function E.captureBase(group)
  local active = IS.Specs.active()
  group = group or active
  local set = IS:Set(group)
  local skipped = 0
  for _, s in ipairs(S.LIST) do
    if group == active and E.claims[s.id] then
      skipped = skipped + 1
    else
      set.slots[s.id] = I.ref(I.invLink(s.id))
    end
  end
  set.init = true
  E.yielded = {}
  IS:Fire("BASE")
  return skipped
end

-- Talent spec changed: hand-picked slots reset, and a spec seen for the first
-- time starts its set from what's worn now.
function E.onSpec(spec)
  E.override = {}
  local set = IS:Set(spec)
  if not set.init then
    E.captureBase(spec)
    IS:Print(string.format("%s: first time on this spec. \"%s\" starts as what you're wearing; "
      .. "change gear and it remembers.", IS.Specs.label(spec), set.name))
  elseif not IS.char.quiet then
    IS:Print(IS.Specs.label(spec) .. ": wearing " .. set.name .. ".")
  end
end

function E.printStatus()
  local ctx = Cond.context()
  IS:Print(string.format("%s%s, zone %s%s", ctx.instanceType == "none" and "open world" or tostring(ctx.instanceName),
    ctx.instanceID and (" (id " .. ctx.instanceID .. ")") or "", tostring(ctx.zone),
    ctx.subzone ~= "" and (" / " .. ctx.subzone) or ""))
  local bn = {}
  for _, b in ipairs(IS.Biomes.LIST) do
    if ctx.biomes and ctx.biomes[b.id] then bn[#bn + 1] = b.name end
  end
  IS:Print("biome: " .. (#bn > 0 and table.concat(bn, ", ") or "unknown") .. " (" .. tostring(ctx.biomeSource) .. ")")
  local names = {}
  for _, r in ipairs(E.active) do names[#names + 1] = r.name end
  IS:Print("active rules: " .. (#names > 0 and table.concat(names, ", ") or "none"))
  if IS.char.paused then IS:Print("paused (/gsw resume).") end
  if E.held > 0 then IS:Print(E.held .. (E.held == 1 and " swap is" or " swaps are") .. " waiting for combat to end.") end
  for inv, ref in pairs(E.missing) do
    IS:Print("missing: " .. I.name(ref) .. " for " .. S.name(inv))
  end
end

----------------------------------------------------------------------
-- Events
----------------------------------------------------------------------
function E.start()
  if E.started then return end
  E.started = true
  E.readyAt = now() + 3
  local looks = 0
  local function first()
    looks = looks + 1
    if looks < 10 and #I.scan() == 0 and C_Timer and C_Timer.After then   -- nothing readable yet
      C_Timer.After(2, first)
      return
    end
    if not IS:Set().init then E.captureBase() end
    E.update()
  end
  if C_Timer and C_Timer.After then C_Timer.After(2, first) else first() end
  if C_Timer and C_Timer.NewTicker then E.ticker = C_Timer.NewTicker(0.5, E.tick) end
  IS:On("RULES", function() E.schedule(0.1) end)
  IS:On("BASE", function() E.schedule(0.1) end)
end

local f = CreateFrame("Frame")
E.frame = f
for _, ev in ipairs({
  "PLAYER_EQUIPMENT_CHANGED", "BAG_UPDATE_DELAYED", "PLAYER_REGEN_ENABLED", "PLAYER_ENTERING_WORLD", "PLAYER_LEAVING_WORLD",
  "ZONE_CHANGED", "ZONE_CHANGED_INDOORS", "ZONE_CHANGED_NEW_AREA", "PLAYER_TARGET_CHANGED",
  "UPDATE_SHAPESHIFT_FORM", "PLAYER_UPDATE_RESTING", "PLAYER_ALIVE", "PLAYER_UNGHOST",
  "UNIT_AURA", "PLAYER_MOUNT_DISPLAY_CHANGED", "UNIT_SPELLCAST_STOP",
  "NAME_PLATE_UNIT_ADDED", "PLAYER_SOFT_INTERACT_CHANGED", "UPDATE_MOUSEOVER_UNIT", "ACTIVE_TALENT_GROUP_CHANGED", "PLAYER_TALENT_UPDATE", "CHARACTER_POINTS_CHANGED",
  "DIEL_CYCLE_CHANGED", "MINIMAP_UPDATE_TRACKING",
}) do
  pcall(f.RegisterEvent, f, ev)   -- some events don't exist on every client
end
f:SetScript("OnEvent", function(_, event, a1)
  if event == "PLAYER_LEAVING_WORLD" then E.away = true return end
  if event == "PLAYER_ENTERING_WORLD" then
    E.away = false
    -- gear "changes" reported while the world loads aren't the player's choice
    E.readyAt = math.max(E.started and E.readyAt or 0, E.started and now() + 2 or math.huge)
  end
  if not IS.char or not E.started then return end
  if event == "PLAYER_EQUIPMENT_CHANGED" then
    E.onEquipChanged(a1)
  elseif event == "UNIT_AURA" or event == "UNIT_SPELLCAST_STOP" then
    if a1 == "player" then E.tick() end
  elseif event == "NAME_PLATE_UNIT_ADDED" or event == "PLAYER_SOFT_INTERACT_CHANGED" or event == "UPDATE_MOUSEOVER_UNIT" then
    E.tick()
  elseif event == "PLAYER_REGEN_ENABLED" then
    local s = E.settle
    if s and s.held then s.held, s.till, s.max = nil, now() + SETTLE, now() + SETTLE_MAX end
    E.schedule(0)
  elseif event == "ACTIVE_TALENT_GROUP_CHANGED" then
    E.noteSpec()
    E.schedule(0.2)
  elseif event == "PLAYER_ENTERING_WORLD" then
    E.tries = {}           -- swaps refused around a loading screen don't count
    E.schedule(1)
  else
    E.schedule(0.2)
  end
end)
