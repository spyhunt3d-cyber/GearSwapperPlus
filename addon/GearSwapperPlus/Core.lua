-- Core.lua: namespace, saved data, event bus, slash commands.
local ADDON, IS = ...
IS = IS or {}
_G.GearSwapperPlus = IS

IS.name = "GearSwapper+"
-- from the TOC, so a release only changes ## Version there
local meta = (C_AddOns and C_AddOns.GetAddOnMetadata) or GetAddOnMetadata
IS.version = (meta and meta(ADDON or "GearSwapperPlus", "Version")) or "?"

----------------------------------------------------------------------
-- Tiny event bus (RULES, BASE, STATE) so the window can refresh.
----------------------------------------------------------------------
local listeners = {}
function IS:On(event, fn)
  listeners[event] = listeners[event] or {}
  table.insert(listeners[event], fn)
end

function IS:Fire(event, ...)
  for _, fn in ipairs(listeners[event] or {}) do
    local ok, err = pcall(fn, ...)
    if not ok then self:Print("error in " .. event .. ": " .. tostring(err)) end
  end
end

function IS:Print(...)
  local parts = {}
  for i = 1, select("#", ...) do parts[#parts + 1] = tostring((select(i, ...))) end
  -- every message starts with a capital, whatever the caller wrote
  local msg = table.concat(parts, " "):gsub("^%l", string.upper)
  print("|cff4fc3f7GearSwapper+|r: " .. msg)
end

----------------------------------------------------------------------
-- Saved data.
--   GearSwapperPlusCharDB (per character): rules, normal gear, paused.
--   GearSwapperPlusDB (account): window position and other UI state.
----------------------------------------------------------------------
local function newChar()
  return {
    schema = 1,
    rules = {},      -- ordered: first rule wins a slot
    nextId = 1,
    sets = {},       -- [talent group] = { name, slots = { [invSlot] = item ref }, init }:
                     -- what to wear when no rule claims a slot, one set per spec
    outfits = {},    -- ordered list of { id, name, icon, slots }: named outfits (Rules.lua)
    nextOutfitId = 1,
    wearing = nil,   -- id of an outfit put on by hand (wins over every rule)
    paused = false,
    quiet = false,   -- true: no chat message per swap
  }
end

function IS:InitDB()
  GearSwapperPlusCharDB = GearSwapperPlusCharDB or newChar()
  local c = GearSwapperPlusCharDB
  for k, v in pairs(newChar()) do
    if c[k] == nil then c[k] = v end
  end
  -- 0.1.0 kept one normal gear set in c.base: it becomes spec 1's set
  if c.base then
    if not c.sets[1] then c.sets[1] = { name = "Normal Gear", slots = c.base, init = c.baseInit and true or false } end
    c.base, c.baseInit = nil, nil
  end
  GearSwapperPlusDB = GearSwapperPlusDB or {}
  GearSwapperPlusDB.ui = GearSwapperPlusDB.ui or {}
  self.char = c
  self.db = GearSwapperPlusDB
end

function IS:SetPaused(on)
  self.char.paused = on and true or false
  self:Print(on and "paused. Gear stays as it is." or "running.")
  self:Fire("STATE")
  if not on and self.Engine then self.Engine.schedule(0) end
end

----------------------------------------------------------------------
-- Slash commands: /gsw, /gearswapper (and /isw, from the old name)
----------------------------------------------------------------------
IS.SLASH_HELP = {
  "/gsw - Open or close the window.",
  "/gsw pause | resume - Stop or restart swapping.",
  "/gsw status - Where you are, which rules apply, and what's missing.",
  "/gsw normal - Save what you're wearing as this spec's set.",
  "/gsw wear <outfit> - Put an outfit on by hand (it wins over every rule).",
  "/gsw takeoff - Take that outfit off again.",
  "/gsw where - Print the current instance name and ID.",
  "/gsw node - What the game reports for the gathering node in front of you.",
  "/gsw quiet - Turn the chat message for each swap on or off.",
  "/gsw voice [on|off] - Play the \"Is it in the bank?\" voice line, or turn it on or off.",
  "/gsw biome - Which biomes you're in, and where that came from.",
  "/gsw biome strip - Show or hide the on-screen biome strip (/biome does the same).",
  "/gsw biome lock | place - Lock or unlock the strip, or put it back under the minimap.",
  "/gsw biome check - The details behind the biomes here, to report a wrong one.",
  "/gsw biome add|remove <biome> - Correct the biomes of this area (subzone or instance).",
  "/gsw biome zone add|remove <biome> - The same, for the whole zone.",
  "/gsw biome clear | reset - No biomes here, or back to the built-in table.",
  "/gsw naked - Birthday Suit: take off everything that can lose durability, or put it back on.",
  "/gsw naked button - Show or hide the Birthday Suit button on your screen.",
  "/gsw tour - A short tour of the window and what GearSwapper+ can do.",
  "/gsw options - Open GearSwapper+ in the game's Options window.",
  "/gsw news - What's new in this version and earlier ones.",
  "/gsw biomelog - Your biome fixes as text to send to the author, so the built-in table can be fixed.",
  "/gsw biomeapi - List any biome function the game client has, and your buffs.",
  "/gsw night [start end] - Day or night now. Hours (server time) are only used if the game can't tell.",
  "/gsw trinkets - Show or hide the trinket buttons (or Alt-Click a trinket slot).",
  "/gsw weapon - Set up the weapon button: one key that swaps between two weapons.",
  "/gsw minimap - Hide or show the minimap button.",
}

function IS:BiomeSlash(rest)
  local strip = self.BiomeStrip
  if rest == "check" then self.Biomes.check() return end
  if strip and strip.COMMANDS[rest] then strip.COMMANDS[rest]() return end
  local B, ctx = self.Biomes, self.Conditions.context()
  local words = {}
  for w in rest:gmatch("%S+") do words[#words + 1] = w end
  local zoneWide = false
  if words[1] == "zone" then zoneWide = true table.remove(words, 1) end
  local op = words[1]
  if op == "add" or op == "remove" then
    local id = B.match(table.concat(words, " ", 2))
    if not id then
      local names = {}
      for _, b in ipairs(B.LIST) do names[#names + 1] = b.name end
      self:Print("which biome? Choose from: " .. table.concat(names, ", "))
      return
    end
    B.edit(ctx, op, id, zoneWide)
    ctx = self.Conditions.context()
  elseif op == "clear" or op == "reset" then
    B.edit(ctx, op, nil, zoneWide)
    ctx = self.Conditions.context()
  end
  local names = {}
  for _, b in ipairs(B.LIST) do
    if ctx.biomes[b.id] then names[#names + 1] = b.name end
  end
  self:Print(B.areaName(ctx) .. ": " .. (#names > 0 and table.concat(names, ", ") or "no biome known")
    .. " (" .. tostring(ctx.biomeSource) .. ")")
end

function IS:Slash(msg)
  local cmd, rest = (msg or ""):lower():match("^%s*(%S*)%s*(.-)%s*$")
  cmd, rest = cmd or "", rest or ""
  if cmd == "" then
    if not self.UI then self:Print("the window file didn't load. Restart the game client.") return end
    local ok, err = pcall(self.UI.Toggle, self.UI)
    if not ok then self:Print("|cfff26666window error:|r " .. tostring(err)) end
  elseif cmd == "pause" then
    self:SetPaused(true)
  elseif cmd == "resume" or cmd == "unpause" then
    self:SetPaused(false)
  elseif cmd == "status" then
    self.Engine.printStatus()
  elseif cmd == "normal" or cmd == "base" then
    self.Engine.captureBase()
    self:Print(self:Set().name .. " saved from what you're wearing.")
  elseif cmd == "wear" then
    local want = rest:lower():gsub("^%s+", ""):gsub("%s+$", "")
    for _, o in ipairs(self.Rules.outfits()) do
      if o.name:lower() == want then
        self.Rules.wear(o.id)
        self:Print("wearing " .. o.name .. " by hand (/gsw takeoff to stop).")
        return
      end
    end
    local names = {}
    for _, o in ipairs(self.Rules.outfits()) do names[#names + 1] = o.name end
    self:Print("no outfit called \"" .. want .. "\". Outfits: " .. (#names > 0 and table.concat(names, ", ") or "none yet"))
  elseif cmd == "takeoff" then
    self.Rules.wear(nil)
    self:Print("outfit taken off.")
  elseif cmd == "node" then
    local G = self.Gather
    local on = G.softTargetOn()
    self:Print("interact-key soft targeting: " .. (on == nil and "unknown" or (on and "on" or "off (nodes count only under the mouse)")))
    for _, unit in ipairs({ "softinteract", "mouseover" }) do
      if UnitExists and UnitExists(unit) then
        local data = C_TooltipInfo and C_TooltipInfo.GetUnit and C_TooltipInfo.GetUnit(unit)
        local texts = {}
        for _, l in ipairs(type(data) == "table" and data.lines or {}) do texts[#texts + 1] = tostring(l.leftText) end
        self:Print(unit .. ": " .. tostring(UnitName(unit)) .. " | " .. table.concat(texts, " | "))
      else
        self:Print(unit .. ": nothing")
      end
    end
    G.scan()
    self:Print("node: " .. (G.describe() or "none"))
  elseif cmd == "bagtest" then
    -- Test for equipping by bag position: prints "/equipslot 16 <bag> <slot>" for each weapon in the bags.
    local found = 0
    for b = 0, 4 do
      local n = C_Container and C_Container.GetContainerNumSlots and C_Container.GetContainerNumSlots(b) or 0
      for s = 1, n do
        local link = C_Container.GetContainerItemLink(b, s)
        local classID = link and C_Item and C_Item.GetItemInfoInstant and select(6, C_Item.GetItemInfoInstant(link))
        if classID == 2 then
          found = found + 1
          self:Print(link .. "  ->  type: /equipslot 16 " .. b .. " " .. s)
        end
      end
    end
    if found == 0 then self:Print("no weapons in your bags. Put a spare one in and try again.") end
  elseif cmd == "where" then
    local ctx = self.Conditions.context()
    self:Print(string.format("%s (type %s, instance id %s), zone %s / %s",
      tostring(ctx.instanceName), tostring(ctx.instanceType), tostring(ctx.instanceID),
      tostring(ctx.zone), tostring(ctx.subzone)))
  elseif cmd == "biome" or cmd == "biomes" then
    self:BiomeSlash(rest)
  elseif cmd == "options" or cmd == "config" then
    if self.OptionsPanel then self.OptionsPanel.openGame() end
  elseif cmd == "news" then
    self.News.open(self.char.newsSeen ~= self.version and self.char.newsSeen or nil)
  elseif cmd == "biomelog" then
    self.UI.biomeReport()
  elseif cmd == "biomeapi" then
    local hits = self.Biomes.probe()
    self:Print(#hits > 0 and ("found: " .. table.concat(hits, ", ")) or "the client has no function named after biomes.")
    local auras = self.Biomes.auras()
    self:Print("your buffs and debuffs: " .. (#auras > 0 and table.concat(auras, ", ") or "none"))
  elseif cmd == "night" then
    local s, e = rest:match("^(%d+)%s+(%d+)$")
    s, e = tonumber(s), tonumber(e)
    if s and e and s < 24 and e < 24 then
      self.db.night = { start = s, stop = e }
      self:Fire("RULES")
    elseif rest ~= "" then
      self:Print("use /gsw night <start hour> <end hour>, for example /gsw night 21 6 (server time, 0-23).")
      return
    end
    local day = self.Conditions.gameDay()
    if day ~= nil then
      self:Print("the game says it's " .. (day and "day" or "night") .. " now. Your hours below are only used if the game can't say.")
    end
    local cs, ce = self.Conditions.nightHours()
    local h, m = GetGameTime()
    self:Print(string.format("night is %02d:00-%02d:00 server time. Server time now %02d:%02d, so it's %s.",
      cs, ce, h, m, self.Conditions.isNight() and "night" or "day"))
  elseif cmd == "trinkets" or cmd == "trinket" then
    if self.TrinketUI then self.TrinketUI.setAll(not self.Trinkets.anyOn()) end
  elseif cmd == "weapon" or cmd == "weapons" then
    if self.WeaponUI then self.WeaponUI.toggleSetup() end
  elseif cmd == "minimap" then
    if self.Minimap then self.Minimap.toggle() end
  elseif cmd == "quiet" then
    self.char.quiet = not self.char.quiet
    self:Print(self.char.quiet and "swap messages off." or "swap messages on.")
  elseif (cmd == "naked" or cmd == "birthday") and rest == "button" then
    if self.NakedUI then self.NakedUI.setShown(not self.NakedUI.isShown()) end
  elseif cmd == "naked" or cmd == "birthday" then
    local on = not self.Rules.isNaked()
    self.Rules.setNaked(on)
    self:Print(on and "Birthday Suit: taking off everything that can lose durability. /gsw naked again to dress up." or "dressing up.")
  elseif cmd == "tour" or cmd == "tutorial" then
    if self.Tour then self.Tour.start() end
  elseif cmd == "voice" then
    if rest == "off" or rest == "on" then
      self.db.bankVoice = (rest == "on")
      self:Print("\"Is it in the bank?\" voice " .. rest .. ".")
    elseif not self.Engine.sayMissing(true) then
      self:Print("no voice file. Put bank.ogg or bank.mp3 in Interface\\AddOns\\GearSwapperPlus\\Sounds and restart the game.")
    end
  else
    for _, line in ipairs(self.SLASH_HELP) do self:Print(line) end
  end
end

SLASH_GEARSWAPPERPLUS1 = "/gsw"
SLASH_GEARSWAPPERPLUS2 = "/gearswapper"
SLASH_GEARSWAPPERPLUS3 = "/isw"          -- the old name's command still works
-- Only ever add to SlashCmdList. Assigning the global itself taints it, and the game
-- reads it before every emote and slash command, so those get blocked in our name.
SlashCmdList["GEARSWAPPERPLUS"] = function(msg) IS:Slash(msg) end

----------------------------------------------------------------------
-- Startup
----------------------------------------------------------------------
local boot = CreateFrame("Frame")
boot:RegisterEvent("ADDON_LOADED")
boot:RegisterEvent("PLAYER_LOGIN")
boot:SetScript("OnEvent", function(self, event, name)
  if event == "ADDON_LOADED" and name == ADDON then
    IS:InitDB()
  elseif event == "PLAYER_LOGIN" then
    if not IS.char then IS:InitDB() end
    if IS.Engine then IS.Engine.start() end
  end
end)
