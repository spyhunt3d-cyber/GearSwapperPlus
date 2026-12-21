-- tools/ui_smoke.lua: builds the window against do-nothing frames and refreshes it
-- in every mode, to catch nil errors. It draws nothing. Run from tools/: lua ui_smoke.lua
local ADDON_DIR = os.getenv("IS_ADDON") or "../addon/ItemSwapper/"
unpack = unpack or table.unpack

local RET = { GetWidth = 100, GetHeight = 20, IsShown = true, HasFocus = false, IsEnabled = true, GetText = "x" }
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
for _, f in ipairs({ "Core", "Slots", "Items", "Instances", "Biomes", "Conditions", "Rules", "Engine", "UI/Window", "UI/Minimap", "UI/Options" }) do
  assert(loadfile(ADDON_DIR .. f .. ".lua"))("ItemSwapper", IS)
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
IS.Minimap.build()
IS.Minimap.toggle()
print("ui smoke ok")
