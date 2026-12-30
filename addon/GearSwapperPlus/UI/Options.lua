-- UI/Options.lua: an entry in the game's Options > AddOns list with a button
-- that opens the addon's own window (/gsw) and a few chat settings.
local _, IS = ...
IS = IS or {}

local O = {}
IS.OptionsPanel = O

function O.open()
  if SettingsPanel and SettingsPanel:IsShown() then
    if HideUIPanel then HideUIPanel(SettingsPanel) else SettingsPanel:Hide() end
  elseif InterfaceOptionsFrame and InterfaceOptionsFrame:IsShown() then
    if HideUIPanel then HideUIPanel(InterfaceOptionsFrame) else InterfaceOptionsFrame:Hide() end
  end
  IS.UI:Open()
end

-- Settings shown both here and in the window's Options menu.
O.SETTINGS = {
  { key = "mountbg", label = "No mounted gear in battlegrounds",
    note = "Rules with the Mounted condition stay off there, so you keep your PvP gear on while riding. Saved per character.",
    get = function() return IS.char ~= nil and IS.char.noMountBG == true end,
    set = function(on)
      if not IS.char then return end
      IS.char.noMountBG = on or nil
      if IS.Engine and IS.Engine.schedule then IS.Engine.schedule(0) end
    end },
  { key = "swaps", label = "Show a message for each swap",
    note = "Only you see it. Warnings, such as a missing item, always show. Same as /gsw quiet. Saved per character.",
    get = function() return not (IS.char and IS.char.quiet) end,
    set = function(on) if IS.char then IS.char.quiet = not on end end },
  { key = "voice", label = "Say \"Is it in the bank?\" out loud",
    note = "When gear for a rule or set isn't in your bags. /gsw voice plays it.",
    get = function() return not (IS.db and IS.db.bankVoice == false) end,
    set = function(on)
      if not IS.db then return end
      IS.db.bankVoice = on
      if on and IS.Engine then IS.Engine.sayMissing(true) end
    end },
  { key = "news", label = "Show What's New after updates",
    note = "Opens once per character after GearSwapper+ is updated. /gsw news shows it any time.",
    get = function() return not (IS.db and IS.db.newsPopup == false) end,
    set = function(on) if IS.db then IS.db.newsPopup = on end end },
  { key = "biome", label = "Offer to send biome fixes",
    note = "After you use Fix Biomes, show the text to send so the built-in table can be fixed. /gsw biomelog.",
    get = function() return not (IS.db and IS.db.biomePrompt == false) end,
    set = function(on) if IS.db then IS.db.biomePrompt = on end end },
  { key = "strip", label = "Show the biome strip",
    note = "The biomes you're standing in, on screen. Right-click it for options. Same as /biome.",
    get = function() return IS.BiomeStrip and IS.BiomeStrip.isShown() end,
    set = function(on) if IS.db and IS.BiomeStrip then IS.BiomeStrip.setShown(on) end end },
  { key = "trinkets", label = "Show the trinket buttons",
    note = "Both of them. Alt-Click a trinket slot for just one. Same as /gsw trinkets. Saved per character.",
    get = function() return IS.char and IS.Trinkets.anyOn() end,
    set = function(on) if IS.char and IS.TrinketUI then IS.TrinketUI.setAll(on) end end },
  { key = "weapon", label = "Show the weapon button",
    note = "One key that swaps between two weapons. Set it up with /gsw weapon. Saved per character.",
    get = function() return IS.char ~= nil and IS.Weapons.opts().on == true end,
    set = function(on) if IS.char and IS.WeaponUI then IS.WeaponUI.setShown(on) end end },
  { key = "naked", label = "Show the Birthday Suit button",
    note = "One click takes off everything that can lose durability, so dying costs no repairs; another puts it back. Same as /gsw naked button. Saved per character.",
    get = function() return IS.NakedUI ~= nil and IS.NakedUI.isShown() end,
    set = function(on) if IS.char and IS.NakedUI then IS.NakedUI.setShown(on) end end },
  { key = "minimap", label = "Show the minimap button",
    note = "Same as /gsw minimap.",
    get = function() return IS.Minimap ~= nil and IS.Minimap.isShown() end,
    set = function(on)
      if not IS.Minimap then return end
      if on ~= IS.Minimap.isShown() then IS.Minimap.toggle() end
    end },
}

-- Open this page in the game's Options window.
function O.openGame()
  if not O.registered then O.register() end
  if Settings and Settings.OpenToCategory and O.category then
    local id = (O.category.GetID and O.category:GetID()) or O.category.ID
    if pcall(Settings.OpenToCategory, id) then return true end
  end
  if InterfaceOptionsFrame_OpenToCategory and O.panel then
    InterfaceOptionsFrame_OpenToCategory(O.panel)
    InterfaceOptionsFrame_OpenToCategory(O.panel) -- the old client needs it twice
    return true
  end
  IS:Print("open Esc > Options > AddOns > GearSwapper+.")
end

function O.register()
  if O.registered then return end
  local f = CreateFrame("Frame", "GearSwapperPlusOptionsPanel")
  f.name = "GearSwapper+"
  local logo = f:CreateTexture(nil, "ARTWORK")
  logo:SetTexture("Interface\\AddOns\\GearSwapperPlus\\Art\\logo")
  logo:SetSize(48, 48)
  logo:SetPoint("TOPLEFT", 16, -16)
  local title = f:CreateFontString(nil, "ARTWORK", "GameFontNormalLarge")
  title:SetPoint("TOPLEFT", logo, "TOPRIGHT", 10, -6)
  title:SetText("GearSwapper+")
  local sub = f:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
  sub:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -6)
  sub:SetText("Version " .. IS.version .. ". Rules, outfits and gear sets are in the addon's own window.")
  local b = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
  b:SetSize(180, 26)
  b:SetPoint("TOPLEFT", logo, "BOTTOMLEFT", 0, -16)
  b:SetText("Open GearSwapper+")
  b:SetScript("OnClick", O.open)
  local hint = f:CreateFontString(nil, "ARTWORK", "GameFontDisableSmall")
  hint:SetPoint("LEFT", b, "RIGHT", 10, 0)
  hint:SetText("Or type /gsw.")

  local head = f:CreateFontString(nil, "ARTWORK", "GameFontNormal")
  head:SetPoint("TOPLEFT", b, "BOTTOMLEFT", 0, -24)
  head:SetText("Settings")
  O.boxes = {}
  local prev = head
  for i, def in ipairs(O.SETTINGS) do
    local cb = CreateFrame("CheckButton", nil, f, "UICheckButtonTemplate")
    cb:SetSize(26, 26)
    cb:SetPoint("TOPLEFT", prev, "BOTTOMLEFT", i == 1 and -4 or 0, i == 1 and -6 or -12)
    local label = f:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
    label:SetPoint("LEFT", cb, "RIGHT", 4, 1)
    label:SetText(def.label)
    local note = f:CreateFontString(nil, "ARTWORK", "GameFontDisableSmall")
    note:SetPoint("TOPLEFT", label, "BOTTOMLEFT", 0, -4)
    note:SetText(def.note)
    cb:SetScript("OnClick", function(self)
      def.set(self:GetChecked() and true or false)
      if IS.UI and IS.UI.closeMenu then IS.UI.closeMenu() end
    end)
    O.boxes[def.key] = cb
    prev = cb
  end
  O.swapBox = O.boxes.swaps
  local function sync()
    for _, def in ipairs(O.SETTINGS) do O.boxes[def.key]:SetChecked(def.get() and true or false) end
  end
  O.sync = sync
  f:SetScript("OnShow", sync)
  sync()
  O.panel = f
  if Settings and Settings.RegisterCanvasLayoutCategory and Settings.RegisterAddOnCategory then
    O.category = Settings.RegisterCanvasLayoutCategory(f, f.name)
    Settings.RegisterAddOnCategory(O.category)
  elseif InterfaceOptions_AddCategory then
    InterfaceOptions_AddCategory(f)
  else
    return
  end
  O.registered = true
end

local ev = CreateFrame("Frame")
ev:RegisterEvent("PLAYER_LOGIN")
ev:SetScript("OnEvent", function() pcall(O.register) end)
